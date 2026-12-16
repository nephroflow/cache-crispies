# frozen_string_literal: true

module CacheCrispies
  # The direct writer bypasses caching and retains empty nested objects.
  class JsonBuilder < HashBuilder
    def self.collection(models, serializer, options)
      models.map { |model| new(serializer.new(model, options)).call }
    end

    def call
      return if serializer.model.nil?

      hash = {}
      serializer.attributes_by_nesting.each do |nesting, attributes|
        target = nesting.reduce(hash) { |parent, key| parent[key] ||= {} }
        attributes.each do |attribute|
          next unless show?(attribute)

          value = value_for(attribute)
          if attribute.key
            target[attribute.key] = value
          else
            target.merge!(value)
          end
        end
      end
      hash
    end

    private

    def value_for(attribute)
      options = serializer.options
      attribute.value_for(target_for(attribute), options) do |value|
        nested = attribute.serializer
        plan = Plan.new(nested, value, collection: attribute.collection, **options)
        if attribute.key && plan.collection?
          JsonBuilder.collection(value, nested, options)
        else
          JsonBuilder.new(nested.new(value, options)).call
        end
      end
    end
  end
end
