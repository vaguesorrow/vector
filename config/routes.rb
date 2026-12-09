Rails.application.routes.draw do
  namespace :admin do
    root "dashboard#index"
    resources :admission_options, only: %i[index new create edit update] do
      patch :archive, on: :member
    end
    resources :universities, only: %i[new create], controller: :admission_catalog, defaults: { catalog: "universities" }
    resources :programs, only: %i[new create], controller: :admission_catalog, defaults: { catalog: "programs" }
    resources :admission_methods, only: %i[new create], controller: :admission_catalog,
      defaults: { catalog: "admission_methods" }
    resources :post_reports, only: %i[index show] do
      patch :close, on: :member
      patch :hide_post, on: :member
      patch "comments/:comment_id/hide", action: :hide_comment, on: :member, as: :hide_comment
    end
    resources :users, only: :index do
      resource :block, only: %i[create destroy], controller: :user_blocks
    end
    resources :articles, except: :show do
      match :preview, on: :member, via: %i[get post patch]
      post :preview, on: :collection
    end
    resources :tags, only: %i[index new create edit update destroy]
    resources :quizzes, except: :show do
      match :preview, on: :member, via: %i[get post patch]
      post :preview, on: :collection
    end
    resources :subscribers, only: :index
    resources :invitation_requests, only: :index do
      post :deliver, on: :member
    end
  end

  resources :subscribers, only: :create
  resources :invitation_requests, only: :create
  resources :posts, only: %i[index show create edit update destroy] do
    resources :comments, controller: :post_comments, only: %i[create edit update destroy]
    resource :like, controller: :post_likes, only: %i[create destroy]
    resources :reports, controller: :post_reports, only: :create
  end
  resources :articles, only: %i[index show]
  get "catalog", to: "catalog#index"
  resources :saves, only: %i[index create destroy]

  devise_for :users, controllers: { registrations: "users/registrations" }
  resource :profile, only: %i[show edit update]
  resources :admission_routes, only: %i[show new create], path: "profile/routes" do
    get :choices, on: :collection
    patch "steps/:step_id/checklist/:item_id", on: :member, action: :update_checklist, as: :checklist
  end
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      namespace :miniapp do
        resources :articles, only: %i[index show], constraints: { id: /[0-9]+/ }
      end
      namespace :me do
        resources :routes, only: %i[index create]
        resources :admission_options, only: :index
        resources :deadlines, only: :index
      end
    end
  end
  root "pages#index"
  get "index.html", to: "pages#index", as: :index
  get "about.html", to: "pages#about", as: :about
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
