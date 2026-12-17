# frozen_string_literal: true

require "fileutils"
require_relative "injections"

class Oriente
  include Injections

  def initialize(verbose = false)
    @verbose = verbose
  end

  def run
    # In the future, we could also scaffold a Rails app for them if they wish.
    unless Dir.exist? "app"
      abort <<~END
      Oriente must be ran in a Rails project.

      To scaffold a Rails app, run:
      rails new <app_name>
      END
    end

    create_controllers
    create_models
    create_views
    add_routes

    `rails db:migrate`

    # I know the file name can be named 'gemfile' too, but Rails specifically uses 'Gemfile', so this is of no concern.
    unless File.exist? "Gemfile"
      content = File.read "Gemfile"
      content.gsub! '# gem "bcrypt", "~> 3.1.7"', 'gem "bcrypt", "~> 3.1.7"'
      File.write "Gemfile", content
    end

    `bundle install --quiet`

    add_current_user_helper
  end

  def add_current_user_helper
    path = File.join "app", "controllers", "application_controller.rb"

    return unless File.exist? path

    contents = File.read path

    return if contents.include? "current_user"

    injection = current_user_helper
    contents.gsub! "class ApplicationController < ActionController::Base", "class ApplicationController < ActionController::Base\n#{injection}"

    File.write path, contents

    puts "\n"
    log "~> Added current_user helper method to ApplicationController"
  end

  def create_landing
    controller_path = File.join "app", "controllers", "pages_controller.rb"

    controller_contents = landing_controller_contents

    File.write controller_path, controller_contents
    log "Created PagesController"

    view_path = File.join "app", "views", "pages"

    view_contents = landing_view_contents

    # TODO: add duplicate checks here

    # This check may be redundant
    FileUtils.mkdir_p view_path unless Dir.exist? view_path

    view_file = File.join view_path, "landing.html.erb"

    File.write view_file, view_contents unless File.exist? view_file

    log "Created landing page"

    routes_path = File.join("config", "routes.rb")

    unless File.exist? routes_path
      routes_contents = File.read routes_path

      routes_contents.gsub!("Rails.application.routes.draw do", "Rails.application.routes.draw do\n  root to: 'pages#landing'\n")

      File.write routes_path, routes_contents

      log "added root route"
    end
  end

  private

  def create_controllers
    user_contents = Injections.user_contents
    if File.exist? File.join("app", "controllers", "users_controller.rb")
      log "UsersController already exists — skipping"
    else
      File.write(File.join("app", "controllers", "users_controller.rb"), user_contents)
    end

    session_contents = session_controller_contents

    if File.exist? File.join("app", "controllers", "sessions_controller.rb")
      log "SessionsController already exists — skipping"
    else
      File.write(File.join("app", "controllers", "sessions_controller.rb"), session_contents)
      log "~> Scaffolded UsersController and SessionsController"
    end
  end

  def create_models
    if File.exist? File.join("app", "models", "user.rb")
      log "User model already exists — skipping"
    else
      `rails g model User name:string email:string password:string`
    end

    path = File.join("app", "models", "user.rb")

    unless File.exist? path
      model_contents = File.read path

      injection = model_contents

      unless model_contents.include? "has_secure_password"
        model_contents.gsub! "class User < ApplicationRecord\n", "class User < ApplicationRecord\n#{injection}"
        File.write path, model_contents
        log "~> Scaffolded User model"
      end
    end
  end

  def create_views
    views_path = File.join "app", "views"

    if Dir.exist? File.join(views_path, "users")
      log "users view directory already exists — skipping"
    else
      FileUtils.mkdir File.join(views_path, "users")
    end

    users_new_content = new_user_contents

    if File.exist? File.join(views_path, "users", "new.html.erb")
      log "users/new.html.erb already exists — skipping"
    else
      File.write File.join(views_path, "users", "new.html.erb"), users_new_content
      log "~> Scaffolded users/new.html.erb"
    end

    if Dir.exist? File.join(views_path, "sessions")
      log "sessions view directory already exists — skipping"
    else
      FileUtils.mkdir File.join(views_path, "sessions")
    end

    sessions_new_content = new_session_contents

    if File.exist? File.join(views_path, "sessions", "new.html.erb")
      log "sessions/new.html.erb already exists — skipping"
    else
      File.write File.join(views_path, "sessions", "new.html.erb"), sessions_new_content
      log "~> Scaffolded sessions/new.html.erb"
    end
  end

  def add_routes
    routes = File.join "config", "routes.rb"

    unless File.exist? routes
      route_content = File.read routes

      injection = Injections.routes

      unless route_content.include? "resources :users"
        route_content.gsub!("Rails.application.routes.draw do", "Rails.application.routes.draw do\n#{injection}")
        File.write routes, route_content
        log "Scaffolded routes"
      end
    end
  end

  # A DRYer way to puts
  def log(message)
    puts "~>" + message if @verbose
  end
end