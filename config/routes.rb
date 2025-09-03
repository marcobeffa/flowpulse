
Rails.application.routes.draw do
  get "pages/home"
  get "pages/about"
  # config/routes.rb
  resource :session,   only: %i[new create destroy]
  get "/magic/:token", to: "magic_links#show", as: :magic_login

  namespace :admin do
    resources :users, only: %i[index new create]
   # config/routes.rb
   resource :active_brand, only: :update # PATCH /admin/active_brand
  end

  resource :session
  resources :passwords, param: :token
  root "pages#home"

    #  root "list_items#index"

    resources :list_items do
      member do
        get :export_yaml
        patch :toggle_expanded
        patch :move
        patch :indent
        patch :outdent
        post :create_link
      end
      collection do
        patch :sort
      end
    end

  # Routes per link
  get "/links/choose", to: "links#choose"
  post "/links/create", to: "links#create"
  delete "/links/:id", to: "links#destroy", as: "destroy_link"
  get "/links/:id", to: "links#show", as: "show_link"
  get "/robots.txt",  to: "seo#robots"
  get "/sitemap.xml", to: "seo#sitemap", defaults: { format: :xml }
end
