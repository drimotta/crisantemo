# frozen_string_literal: true

module Crisantemo
  module Repos
    # Counts for the admin dashboard's stat tiles.
    class AdminStatsRepo < Crisantemo::DB::Repo
      # Posts by state, and other content.
      #
      # - published: not deleted, date passed, at least one translation live
      # - scheduled: not deleted, future date, at least one translation live
      # - drafts: not deleted, no translation published yet
      # - deleted: soft-deleted posts
      Counts = Data.define(:published, :scheduled, :drafts, :deleted, :pages, :tags, :users)

      # @param now [Time] the current time, in UTC
      # @return [Counts]
      def counts(now:)
        live = db[:post_translations].exclude(published_version_id: nil).select(:post_id)
        active = db[:posts].where(deleted_at: nil)

        Counts.new(
          published: active.where(id: live).where { published_at <= now }.count,
          scheduled: active.where(id: live).where { published_at > now }.count,
          drafts: active.exclude(id: live).count,
          deleted: db[:posts].exclude(deleted_at: nil).count,
          pages: db[:pages].where(deleted_at: nil).count,
          tags: db[:tags].count,
          users: db[:users].count
        )
      end

      private

      def db = posts.dataset.db
    end
  end
end
