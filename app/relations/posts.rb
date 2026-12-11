# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `posts` table; the schema is inferred from the
    # database (see config/db/migrate).
    class Posts < Crisantemo::DB::Relation
      schema :posts, infer: true
    end
  end
end
