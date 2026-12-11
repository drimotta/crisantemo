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

    # Token every admin form must send back as `_csrf`.
    expose :csrf_token, layout: true do |csrf_token: nil|
      csrf_token
    end

    expose :page_title, layout: true do
      "Admin"
    end
  end
end
