class HardJob
  include Sidekiq::Job

  def perform(*args)
    logger.info(
      message: "Hard job completed",
      args: args,
      job_class: self.class.name
    )
  end
end
