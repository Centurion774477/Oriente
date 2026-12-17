# frozen_string_literal: true

# Injections to be inserted in files inside engine.rb
module Injections
  module_function

  def user_contents
    <<~END
      class UsersController < ApplicationController
        def new
          @user = User.new
        end

        def create
          @user = User.new user_params

          if @user.save
            session[:user_id] = @user.id
            # add your redirect here!
          else
            render :new, status: :unprocessable_entity
          end
        end
    
        private

        def user_params
          # add any special params here!
          params.require(:user).permit(:name, :email, :password)
        end
      end
    END
  end

  def current_user_helper
    <<'INJECTION'
    helper_method :current_user
  
    private
  
    def current_user
      @current_user ||= User.find_by(id: session[:user_id])
    end
INJECTION
  end

  def landing_controller_contents
    <<~END
      class PagesController < ApplicationController
        def landing
        end
      end 
    END
  end

  def landing_view_contents
    <<~END
    <h1>Your site</h1>
    
    <%= link_to "Sign up", "/users/new" %>
    <%= link_to "Log in", "/sessions/new" %>
    END
  end

  def session_controller_contents
    <<~END
      class SessionsController < ApplicationController
        def new
        end

        def create
        end

        def destroy
        end
      end
    END
  end

  def model_contents
    <<~END
          has_secure_password
    
          validates :email, presence: true, uniqueness: true
          validates :name, presence: true
      END
  end

  def new_user_contents
    <<~END
    <h1>
      Sign up
    </h1>

    <% if @user.errors.any? %>
      <ul>
        <% @user.errors.full_messages.each do |message| %>
          <li><%= message %></li>
        <% end %>
      </ul>
    <% end %>
    
    <%= form_with model: @user do |form| %>
      <%= form.label :name %> <br>
      <%= form.text_field :name, autofocus: true %> <br>
      
      <%= form.label :email %> <br>
      <%= form.email_field :email %> <br>
    
      <%= form.label :password %> <br>
      <%= form.password_field :password %> <br>
    
      <br>
      <%= form.submit "Create Account" %>
    <% end %>
    END
  end

  def new_session_contents
    <<~END
    <h1>
      Sign in
    </h1>
    
    <%= flash[:alert] %>
    
    <%= form_with url: "/sessions" do |form| %>
      <%= form.label :email %> <br>
      <%= form.email_field :email, autofocus: true %> <br>
    
      <%= form.label :password %> <br>
      <%= form.password_field :password %> <br>
    
      <br>
      <%= form.submit "Sign in" %>
    <% end %>
    END
  end

  def routes
    <<~END
          resources :users, only: %i[new create]
          resource :session, only: %i[new create destroy]
      END
  end
end
