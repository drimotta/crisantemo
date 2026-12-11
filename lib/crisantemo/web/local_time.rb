# frozen_string_literal: true

require "tzinfo"

module Crisantemo
  module Web
    # Converts between UTC times and the `datetime-local` form inputs of the
    # admin panel, which are in the site time zone.
    module LocalTime
      module_function

      INPUT_FORMAT = /\A(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})\z/

      # @param value [String] "YYYY-MM-DDTHH:MM" in `time_zone`
      # @param time_zone [String] an IANA zone, e.g. "America/Sao_Paulo"
      # @return [Time, nil] the UTC time, or nil when the value is invalid
      def parse(value, time_zone)
        match = INPUT_FORMAT.match(value.to_s.strip) or return
        year, month, day, hour, minute = match.captures.map(&:to_i)
        zone = TZInfo::Timezone.get(time_zone)
        # Ambiguous local times (the DST fall-back hour) take the earlier one.
        zone.local_to_utc(Time.utc(year, month, day, hour, minute), &:first).utc
      rescue ArgumentError, TZInfo::PeriodNotFound
        nil
      end

      # @param time [Time] a UTC time
      # @return [String] the value for a datetime-local input
      def input(time, time_zone)
        TZInfo::Timezone.get(time_zone).to_local(time).strftime("%Y-%m-%dT%H:%M")
      end
    end
  end
end
