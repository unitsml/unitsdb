# frozen_string_literal: true

# IEC 62720 (IEC CDD) mapping and conversion consistency report — unitsdb#194.
#
# Reads the openCDD database.json and checks the UnitsDB register against it:
#   - every `iec-62720` identifier in units.yaml is a well-formed CDD IRDI,
#     unique, and present in the corpus;
#   - for every mapped unit whose CDD record carries a UnitsML
#     Float64ConversionFrom to an SI digital framework target, the unit's SI
#     factor and dimension vector (canonical_conversion, or the root_units
#     chain) agree with the CDD conversion, within CDD's printed precision
#     (CDD prints most factors to 6-7 significant digits);
#   - the units without an IEC CDD map are counted and listed.
#
# Writes reports/iec-62720/coverage.json and coverage.md. Exits 1 on a
# malformed, duplicate or missing identifier, or on an unexplained dimension,
# factor or offset mismatch.
#
# This replaces the 2026-10-30 (#134) importer: unitsdb#195 and #196 landed
# the conversions and the identifiers, so the script now verifies the
# register against the corpus instead of importing from it.
#
# Usage: ruby scripts/import_iec62720.rb <database.json> [unitsdb-root=.]

require "json"
require "yaml"
require "rexml/document"
require "pathname"

CORPUS = ARGV[0] || "/Users/mulgogi/src/opencdd/data-private/data/iec-62720/database.json"
ROOT = Pathname.new(ARGV[1] || __dir__).join("..").expand_path

IRDI = /\A0112\/2\/\/\/62720#[A-Z]{3}\d{3}\z/
# SI base unit records (unitsml-ruby/rs base_dimension; NISTu27 gram is the
# mass base for dimensions but takes its 1/1000 factor from canonical data).
BASE_DIM = {
  "NISTu1" => "Length", "NISTu2" => "Mass", "NISTu27" => "Mass",
  "NISTu3" => "Time", "NISTu4" => "ElectricCurrent",
  "NISTu5" => "ThermodynamicTemperature", "NISTu6" => "AmountOfSubstance",
  "NISTu7" => "LuminousIntensity",
}.freeze
SI_DIM = {
  "metre" => "Length", "kilogram" => "Mass", "second" => "Time",
  "ampere" => "ElectricCurrent", "kelvin" => "ThermodynamicTemperature",
  "mole" => "AmountOfSubstance", "candela" => "LuminousIntensity",
}.freeze

def rat(text)
  Rational(text.to_s)
end

units = YAML.load_file(ROOT.join("units.yaml").to_s)["units"]
prefixes = YAML.load_file(ROOT.join("prefixes.yaml").to_s)["prefixes"]
prefix_factor = {}
prefixes.each do |p|
  (p["identifiers"] || []).each do |i|
    prefix_factor[i["id"]] = rat(p["base"])**p["power"].to_i
  end
end

by_id = {}
by_sym = {}
units.each do |u|
  sym = u["symbols"]&.first&.fetch("id", nil)
  by_sym[sym] = u if sym
  (u["identifiers"] || []).each { |i| by_id[i["id"]] ||= u }
end

def nist_id(record)
  (record["identifiers"] || []).each do |i|
    return i["id"] if i["type"] == "nist" && BASE_DIM.key?(i["id"])
  end
  nil
end

def lookup_unit(key, by_id, by_sym)
  by_id[key] || by_sym[key]
end

def expand_root_units(entries, by_id, by_sym)
  dims = Hash.new(0)
  entries.each do |entry|
    target = lookup_unit(entry.dig("unit_reference", "id"), by_id, by_sym)
    return nil unless target
    sub = unit_dims(target, by_id, by_sym, {})
    return nil unless sub
    power = rat(entry["power"] || "1")
    return nil unless power.denominator == 1
    sub.each { |k, v| dims[k] += v * power.numerator }
  end
  dims.reject { |_, v| v.zero? }
end

def unit_dims(record, by_id, by_sym, seen)
  key = record.object_id
  return nil if seen[key]
  seen = seen.merge(key => true)
  return { BASE_DIM[nist_id(record)] => 1 } if nist_id(record)
  return {} if record["logarithmic_conversion"]
  cc = record["canonical_conversion"]
  if cc && cc["factor"]
    roots = cc["root_units"]
    return roots && !roots.empty? ? expand_root_units(roots, by_id, by_sym) : {}
  end
  roots = record["root_units"]
  return nil if roots.nil? || roots.empty?
  roots.each do |entry|
    target = lookup_unit(entry.dig("unit_reference", "id"), by_id, by_sym)
    return nil unless target
    return nil unless unit_dims(target, by_id, by_sym, seen)
  end
  expand_root_units(roots, by_id, by_sym)
end

# Returns [factor, offset, logarithmic?] or nil when the register has no
# conversion path for the unit.
def unit_factor(record, by_id, by_sym, prefix_factor, seen)
  key = record.object_id
  return nil if seen[key]
  seen = seen.merge(key => true)
  return [Rational(1), Rational(0), true] if record["logarithmic_conversion"]
  if nist_id(record)
    return [Rational(1), Rational(0), false] unless nist_id(record) == "NISTu27"
    cc = record["canonical_conversion"]
    return cc ? [rat(cc["factor"]), rat(cc["offset"] || "0"), false] : [Rational(1), Rational(0), false]
  end
  cc = record["canonical_conversion"]
  if cc && cc["factor"]
    return [rat(cc["factor"]), rat(cc["offset"] || "0"), false]
  end
  roots = record["root_units"]
  return nil if roots.nil? || roots.empty?
  factor = Rational(1)
  offset = Rational(0)
  logarithmic = false
  roots.each do |entry|
    target = lookup_unit(entry.dig("unit_reference", "id"), by_id, by_sym)
    return nil unless target
    sub = unit_factor(target, by_id, by_sym, prefix_factor, seen)
    return nil unless sub
    term = sub[0]
    offset += sub[1]
    logarithmic ||= sub[2]
    pf = entry.dig("prefix_reference", "id")
    if pf
      value = prefix_factor[pf]
      return nil unless value
      term *= value
    end
    power = rat(entry["power"] || "1")
    return nil unless power.denominator == 1
    factor *= term**power.numerator
  end
  [factor, offset, logarithmic]
end

def parse_si_target(target)
  name = target.to_s.split("/").last.to_s
  return {} if name == "one" || name.empty?
  dims = Hash.new(0)
  name.split(".").each do |part|
    m = part.match(/\A([a-z]+)(-?\d+)?\z/)
    return nil unless m && SI_DIM[m[1]]
    dims[SI_DIM[m[1]]] += (m[2] || "1").to_i
  end
  dims.reject { |_, v| v.zero? }
end

# The first Float64ConversionFrom to an SI digital framework target in the
# entity's C0105 payload: [factor, offset, dims] or nil.
def cdd_si_conversion(entity, irdi)
  payload = entity.dig("raw_properties", "C0105")
  return nil if payload.nil? || payload.empty?
  doc = REXML::Document.new(payload)
  doc.root.each_element do |unit_el|
    target = unit_el.attributes["xml:id"] || unit_el.attributes["id"]
    next unless target.to_s.start_with?("https://si-digital-framework.org/")
    dims = parse_si_target(target)
    next unless dims
    unit_el.elements.each("Conversions/Float64ConversionFrom") do |cf|
      next unless cf.attributes["initialUnit"] == irdi
      a = rat(cf.attributes["initialAddend"] || "0")
      b = rat(cf.attributes["multiplicand"] || "1")
      c = rat(cf.attributes["divisor"] || "1")
      d = rat(cf.attributes["finalAddend"] || "0")
      factor = b / c
      return [factor, d + factor * a, dims]
    end
  end
  nil
rescue REXML::ParseException
  nil
end

corpus = JSON.parse(File.read(CORPUS))
cdd = {}
corpus.each { |e| cdd[e["irdi"]] = e }

identifiers = []
units.each do |u|
  (u["identifiers"] || []).each do |i|
    identifiers << [u, i["id"]] if i["type"] == "iec-62720"
  end
end
counts = Hash.new(0)
identifiers.each { |_, irdi| counts[irdi] += 1 }
malformed = identifiers.map { |_, irdi| irdi }.reject { |irdi| irdi.match?(IRDI) }
duplicates = counts.select { |_, n| n > 1 }.keys
missing = identifiers.map { |_, irdi| irdi }.reject { |irdi| cdd.key?(irdi) }

entries = []
statuses = Hash.new(0)
identifiers.each do |unit, irdi|
  sym = unit.dig("symbols", 0, "id")
  entity = cdd[irdi]
  entry = { "symbol" => sym, "irdi" => irdi,
            "cdd_name" => entity&.fetch("preferred_name", nil) }
  si = entity && cdd_si_conversion(entity, irdi)
  dims = unit_dims(unit, by_id, by_sym, {})
  factor_info = unit_factor(unit, by_id, by_sym, prefix_factor, {})
  entry["dims"] = dims
  if si.nil?
    status = "no_cdd_conversion"
  else
    cdd_factor, cdd_offset, cdd_dims = si
    entry["cdd_factor"] = cdd_factor.to_s
    entry["cdd_dims"] = cdd_dims
    if dims.nil? || factor_info.nil?
      status = "no_unitsdb_conversion"
    elsif dims != cdd_dims
      status = "dimension_mismatch"
    elsif factor_info[2]
      status = "logarithmic"
    else
      factor, offset, = factor_info
      entry["factor"] = factor.to_s
      rel = cdd_factor.zero? ? Rational(1) : ((factor - cdd_factor).abs / cdd_factor.abs)
      entry["relative_difference"] = rel.to_f
      if offset != cdd_offset
        status = "offset_mismatch"
        entry["offset"] = offset.to_s
        entry["cdd_offset"] = cdd_offset.to_s
      elsif rel <= Rational(1, 10**9)
        status = "agreed"
      elsif rel <= Rational(1, 100_000)
        status = "cdd_rounded"
      else
        status = "factor_mismatch"
      end
    end
  end
  entry["status"] = status
  statuses[status] += 1
  entries << entry
end

mapped_ids = identifiers.map { |_, irdi| irdi }.uniq
unmapped = units.reject do |u|
  (u["identifiers"] || []).any? { |i| i["type"] == "iec-62720" }
end
unmapped_symbols = unmapped.map { |u| u.dig("symbols", 0, "id") }

compared = statuses["agreed"] + statuses["cdd_rounded"]
failures = %w[dimension_mismatch factor_mismatch offset_mismatch].sum { |s| statuses[s] } +
  malformed.size + duplicates.size + missing.size

report = {
  "schema" => "unitsdb/iec-62720-coverage/1",
  "corpus" => CORPUS,
  "entities" => corpus.length,
  "mapping" => {
    "units_total" => units.length,
    "units_mapped" => identifiers.size,
    "units_unmapped" => unmapped.size,
    "identifiers" => identifiers.size,
    "unique_irdis" => mapped_ids.size,
    "malformed" => malformed,
    "duplicates" => duplicates,
    "missing_in_corpus" => missing,
    "unmapped_units" => unmapped_symbols,
  },
  "conversion_check" => {
    "compared" => compared,
    "agreed" => statuses["agreed"],
    "cdd_rounded" => statuses["cdd_rounded"],
    "logarithmic" => statuses["logarithmic"],
    "no_cdd_conversion" => statuses["no_cdd_conversion"],
    "no_unitsdb_conversion" => statuses["no_unitsdb_conversion"],
    "dimension_mismatch" => statuses["dimension_mismatch"],
    "factor_mismatch" => statuses["factor_mismatch"],
    "offset_mismatch" => statuses["offset_mismatch"],
  },
  "entries" => entries,
}

out_dir = ROOT.join("reports", "iec-62720")
out_dir.mkpath
File.write(out_dir.join("coverage.json"), JSON.pretty_generate(report) + "\n")

md = +"# IEC 62720 (IEC CDD) mapping and conversion coverage report\n\n"
md << "Corpus: #{corpus.length} entities (#{CORPUS}).\n\n"
md << "## Mapping\n\n"
md << "| metric | count |\n|---|---|\n"
md << "| UnitsDB units | #{units.length} |\n"
md << "| Units carrying an `iec-62720` identifier | #{identifiers.size} |\n"
md << "| Units without an IEC CDD map | #{unmapped.size} |\n"
md << "| Malformed IRDIs | #{malformed.size} |\n"
md << "| Duplicate IRDIs | #{duplicates.size} |\n"
md << "| IRDIs missing from the corpus | #{missing.size} |\n"
md << "\n## Conversion check against the CDD SI conversions\n\n"
md << "| status | count |\n|---|---|\n"
%w[agreed cdd_rounded logarithmic no_cdd_conversion no_unitsdb_conversion
   dimension_mismatch factor_mismatch offset_mismatch].each do |status|
  md << "| #{status} | #{statuses[status]} |\n"
end
md << "\n- `agreed`: the unit's SI factor and dimension vector equal the CDD "
md << "Float64ConversionFrom to within 1e-9 (relative).\n"
md << "- `cdd_rounded`: the unit's factor is more precise than the 6-7 "
md << "significant digits CDD prints; the difference is at most 1e-5 "
md << "relative.\n"
md << "- `logarithmic`: level units (or units composed from them); CDD "
md << "carries no linear SI conversion for levels.\n"
md << "- `no_cdd_conversion`: the CDD record has no SI Float64ConversionFrom "
md << "(logarithmic, affine-logarithmic or deprecated dose units).\n"
md << "- `no_unitsdb_conversion`: unitsdb carries no linear conversion for "
md << "the unit (the logarithmic frequency intervals octave and decade).\n"
%w[cdd_rounded logarithmic no_cdd_conversion no_unitsdb_conversion dimension_mismatch factor_mismatch offset_mismatch].each do |status|
  rows = entries.select { |e| e["status"] == status }
  next if rows.empty?
  md << "\n### #{status} (#{rows.size})\n\n"
  rows.each do |e|
    detail = if e["relative_difference"]
               "relative difference #{format('%.2e', e['relative_difference'])}"
             end
    md << "- #{e['symbol']} → #{e['irdi']} (#{e['cdd_name']})"
    md << " — #{detail}" if detail
    md << "\n"
  end
end
File.write(out_dir.join("coverage.md"), md)

puts "units: #{units.length}, mapped: #{identifiers.size}, unmapped: #{unmapped.size}"
puts "conversion check: #{report['conversion_check'].reject { |_, v| v.zero? }.map { |k, v| "#{k}=#{v}" }.join(', ')}"
puts "report: #{out_dir}"
exit(failures.zero? ? 0 : 1)
