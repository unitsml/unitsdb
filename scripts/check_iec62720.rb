# frozen_string_literal: true

# Checks the IEC 62720 (IEC CDD) identifiers in units.yaml: each is an
# IRDI of the 0112/2///62720#UAA000 form and no identifier is used twice.
# The corpus cross-check (dimension/factor agreement) is
# scripts/import_iec62720.rb, which needs the openCDD database.

require "yaml"

IRDI = /\A0112\/2\/\/\/62720#[A-Z]{3}\d{3}\z/

units = YAML.load_file(File.join(__dir__, "..", "units.yaml"))["units"]
ids = units.flat_map do |unit|
  (unit["identifiers"] || []).select { |i| i["type"] == "iec-62720" }.map { |i| i["id"] }
end
malformed = ids.reject { |id| id.match?(IRDI) }
duplicates = ids.tally.select { |_, n| n > 1 }.keys

unless malformed.empty? && duplicates.empty?
  warn "malformed iec-62720 identifiers: #{malformed.inspect}" unless malformed.empty?
  warn "duplicate iec-62720 identifiers: #{duplicates.inspect}" unless duplicates.empty?
  exit 1
end

puts "#{ids.size} iec-62720 identifiers: well-formed and unique"
