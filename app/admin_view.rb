# auto_register: false
# frozen_string_literal: true

module Crisantemo
  # Base for admin views: English only, with the admin layout, which shows
  # the navigation and a sign-out form when someone is signed in.
  class AdminView < Crisantemo::View
    config.layout = "admin"

    # The signed-in user, or nil on the sign-in page.
    expose :current_user, layout: true, decorate: false do |current_user: nil|
      current_user
    end

    expose :page_title, layout: true do
      "Admin"
    end

    # The navigation section the current page belongs to ("dashboard",
    # "posts", ...), highlighted in the sidebar. Versions belong to posts.
    SECTIONS = %w[posts pages tags settings users].freeze

    expose :current_section, layout: true do |context:|
      segment = context.request.env["PATH_INFO"].to_s.split("/")[2]
      next "posts" if segment == "versions"

      SECTIONS.include?(segment) ? segment : "dashboard"
    end

    # Messages shown after a redirect, chosen by a code in the query string
    # (?notice=saved or ?error=last_user). Unknown codes show nothing.
    NOTICES = {
      "saved" => "Saved.",
      "created" => "Created.",
      "deleted" => "Deleted.",
      "restored" => "Restored.",
      "published" => "Published.",
      "unpublished" => "Unpublished.",
      "merged" => "Tags merged.",
      "last_user" => "You can't delete the last user.",
      "not_found" => "That item no longer exists."
    }.freeze

    expose :notice, layout: true do |context:|
      params = context.request.params
      if (code = params[:error]) && NOTICES.key?(code)
        {kind: :error, text: NOTICES[code]}
      elsif (code = params[:notice]) && NOTICES.key?(code)
        {kind: :status, text: NOTICES[code]}
      end
    end

    # Field errors of a submitted form, or nil.
    expose :errors, decorate: false do |errors: nil|
      errors
    end
  end
end
