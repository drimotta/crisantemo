# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `post_versions` table; the schema is inferred from the
    # database (see config/db/migrate).
    class PostVersions < Crisantemo::DB::Relation
      schema :post_versions, infer: true
    end
  end
end
