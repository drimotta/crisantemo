# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `languages` table; the schema is inferred from the
    # database (see config/db/migrate).
    class Languages < Crisantemo::DB::Relation
      schema :languages, infer: true
    end
  end
end
