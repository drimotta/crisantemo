# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `pages` table; the schema is inferred from the
    # database (see config/db/migrate).
    class Pages < Crisantemo::DB::Relation
      schema :pages, infer: true
    end
  end
end
