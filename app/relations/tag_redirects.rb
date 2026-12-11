# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `tag_redirects` table (slugs of merged tags).
    class TagRedirects < Crisantemo::DB::Relation
      schema :tag_redirects, infer: true
    end
  end
end
