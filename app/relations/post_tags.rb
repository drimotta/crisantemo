# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `post_tags` table; the schema is inferred from the
    # database (see config/db/migrate).
    class PostTags < Crisantemo::DB::Relation
      schema :post_tags, infer: true
    end
  end
end
