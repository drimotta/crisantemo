# auto_register: false
# frozen_string_literal: true

module Crisantemo
  module Admin
    # Helpers for reading nested form parameters (`names[pt-br]`,
    # `links[0][labels][en]`), whose keys may arrive as symbols or strings.
    module Params
      module_function

      # @return [Hash{String => Object}] the nested hash with string keys, or {}
      def hash(value)
        return {} unless value.respond_to?(:to_h)

        value.to_h.to_h { |key, inner| [key.to_s, inner.respond_to?(:to_h) && !inner.is_a?(String) ? hash(inner) : inner] }
      end

      # @return [Boolean] whether a checkbox was ticked
      def checked?(value) = %w[1 on true].include?(value.to_s)
    end
  end
end
