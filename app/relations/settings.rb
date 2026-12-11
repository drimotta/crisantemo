# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `settings` table (key => JSON value).
    class Settings < Crisantemo::DB::Relation
      schema :settings, infer: true
    end
  end
end
