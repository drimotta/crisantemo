# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `slugs` table; the schema is inferred from the
    # database (see config/db/migrate).
    class Slugs < Crisantemo::DB::Relation
      schema :slugs, infer: true
    end
  end
end
