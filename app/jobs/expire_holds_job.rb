class ExpireHoldsJob < ApplicationJob
  queue_as :default

  def perform
    BookingService.expire_holds
  end
end