class FigmaButtonsController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]

  def index
    # Simple controller for showcasing the Figma button components
    # using the configured design system tokens
  end
end