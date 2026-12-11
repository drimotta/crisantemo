# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `tag_names` table; the schema is inferred from the
    # database (see config/db/migrate).
    class TagNames < Crisantemo::DB::Relation
      schema :tag_names, infer: true
    end
  end
end
