class TweetNotifierJob < ApplicationJob
  queue_as :default

  def perform(*args)
    logger.info(
      message: "TweetNotifier job completed",
      args: args,
      job_class: self.class.name
    )
  end
end
