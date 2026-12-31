# frozen_string_literal: true

# Checks that every unit in units.yaml carries at least one informative
# reference (for example BIPM SI Brochure, NIST SP 811, SI Digital
# Framework, UCUM, QUDT, IEC 62720, or another external source).

require "yaml"

units = YAML.load_file(File.join(__dir__, "..", "units.yaml"))["units"]
missing = units.reject do |unit|
  Array(unit["references"]).any? { |reference| reference["type"] == "informative" }
end.map { |unit| unit["short"] }

unless missing.empty?
  warn "units without an informative reference (#{missing.size}): #{missing.join(', ')}"
  exit 1
end

puts "#{units.size} units: every unit has an informative reference"
