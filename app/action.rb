# auto_register: false
# frozen_string_literal: true

require "hanami/action"
require "dry/monads"

module Crisantemo
  class Action < Hanami::Action
    # Provide `Success` and `Failure` for pattern matching on operation results
    include Dry::Monads[:result]

    include Deps["i18n"]

    before :use_request_language

    private

    # @return [String] the language code chosen by Web::LanguageSuffix
    def language(request)
      Web::LanguageSuffix.language(request.env)
    end

    # The i18n locale is thread-local and threads are reused across
    # requests, so it is set on every request rather than only when it
    # differs from the default.
    def use_request_language(request, _response)
      i18n.locale = language(request).to_sym
    end

    PAGE_PARAM = /\A[1-9]\d{0,6}\z/

    # Reads `?page=N` for paginated listings. Halts with 404 when it is not
    # a positive integer, so crawlers can't generate endless variants.
    #
    # @return [Integer] 1 when absent
    def page_param(request)
      value = request.params[:page]
      return 1 if value.nil?

      halt 404 unless value.to_s.match?(PAGE_PARAM)
      Integer(value, 10)
    end

    # @return [String] a public path under the mount path, in `language`
    def localized_path(request, path, language: language(request))
      Web::Paths.localized(path, language:, default: Web::LanguageSuffix.default_language(request.env),
                                 script_name: request.env["SCRIPT_NAME"].to_s)
    end
  end
end
