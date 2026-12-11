# frozen_string_literal: true

module Crisantemo
  module Actions
    module Admin
      module Translations
        # Shows a translation's newest version exactly as the public post
        # page would, inside the public layout. Only signed-in admins reach
        # it (AdminAction), and it is marked noindex.
        class Preview < Crisantemo::AdminAction
          include Deps["repos.admin_post_repo", "content.post_image", view: "views.posts.show"]

          def handle(request, response)
            post = admin_post_repo.find(request.params[:id].to_i)
            translation = post&.translations&.fetch(request.params[:language].to_s, nil)
            halt 404 unless translation

            # Render in the translation's language, as readers would see it.
            request.env[Web::LanguageSuffix::ENV_KEY] = translation.language
            i18n.locale = translation.language.to_sym
            request.env[PREVIEW_ENV_KEY] = true

            latest = translation.latest
            preview = Repos::PostRepo::PublicPost.new(
              id: post.id, slug: post.slug, language: translation.language, fallback: false,
              title: latest.title, lead: latest.lead, body: latest.body, abstract: latest.abstract,
              published_at: post.published_at, edited_at: nil, tags: [],
              image: post_image.image(post.image_data), image_alt: latest.image_alt,
              languages: post.translations.keys
            )
            response.render(view, post: preview)
          end
        end
      end
    end
  end
end
