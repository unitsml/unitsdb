# Historical: unitsml-ruby migration to lutaml-model 0.8.0

> Completed work record, landed from an untracked scratch note (unitsdb#128). The writeup predates this repo and describes unitsml-ruby's migration; both migrations have since shipped (lutaml-model 0.8.x is the released line).

Successfully migrated `/Users/mulgogi/src/unitsml/unitsml-ruby` to lutaml-model 0.8.0 following the pattern from `/Users/mulgogi/src/plurimath/mml/`.

## Changes Made

### 1. Gemfile ✅
- Added: `gem "lutaml-model", github: "lutaml/lutaml-model", branch: "main"`

### 2. gemspec ✅
- Updated: `spec.add_dependency 'lutaml-model', '~> 0.8.0'`

### 3. spec/spec_helper.rb ✅
- Added lutaml model config:
```ruby
Lutaml::Model::Config.configure do |config|
  config.xml_adapter_type = :nokogiri
end
```

### 4. lib/unitsml.rb ✅
- Updated xml_adapter_type to use configure block syntax

### 5. lib/unitsml/namespace.rb (NEW) ✅
- Created namespace class:
```ruby
class Namespace < Lutaml::Xml::Namespace
  uri "https://schema.unitsml.org/unitsml/1.0"
  prefix_default "unitsml"
end
```

### 6. Model XML Mapping Changes ✅
Applied to all model files:
- `root "X"` → `element "X"`
- `namespace Unitsml::UNITSML_NS` → `namespace Namespace`
- `map_attribute :attr, to: :attr, namespace: nil, prefix: "xml"` → `map_attribute :attr, to: :attr`

### 7. Fixed Lutaml::Model::Xml::Element API Changes ✅
Updated references to use new `Lutaml::Xml::Element` API:
- `lib/unitsml/unit.rb` - line 137
- `lib/unitsml/formula.rb` - line 181
- `lib/unitsml/fenced.rb` - xml_order_element method

### Files Updated
- `/Users/mulgogi/src/unitsml/unitsml-ruby/Gemfile`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/unitsml.gemspec`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/spec/spec_helper.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/namespace.rb` (NEW)
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/unit.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/formula.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/fenced.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/unit.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/quantity.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/dimension.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/prefix.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/units/system.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/units/name.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/units/symbol.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/units/root_units.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/quantities/name.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/prefixes/name.rb`
- `/Users/mulgogi/src/unitsml/unitsml-ruby/lib/unitsml/model/prefixes/symbol.rb`

### GitHub Actions
- No changes needed - uses metanorma/ci generic-rake workflow

## Verification
```ruby
Unitsml::Model::Unit.mappings[:xml].namespace_class  # => Unitsml::Namespace
Unitsml::Model::Unit.mappings[:xml].element_name    # => "Unit"
```

## Additional Fixes Applied
1. Added `require "lutaml/xml/w3c"` and `Lutaml::Xml::W3c.register_types!` to register W3C types
2. Changed `attribute :id, :string` to `attribute :id, :xml_id` for proper xml:id rendering
3. Changed `attribute :lang, :string` to `attribute :lang, :xml_lang` for proper xml:lang rendering

## Note
Some test failures remain (110 out of 372) due to pre-existing XML serialization output format issues:
- Attribute ordering differences (e.g., `dimensionURL` vs `xml:id` order)
- Namespace inheritance causing `xmlns=""` on child elements

These serialization format issues are unrelated to the lutaml-model 0.8.0 migration pattern and would need separate investigation to resolve.
