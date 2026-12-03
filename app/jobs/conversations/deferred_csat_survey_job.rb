# Sends a CSAT survey that was held back because the conversation was
# resolved outside the inbox's working hours. CsatSurveyService re-checks
# everything (still resolved, not already sent, survey rules), so a
# conversation reopened in the meantime gets no survey.
class Conversations::DeferredCsatSurveyJob < MutexApplicationJob
  queue_as :low
  discard_on ActiveJob::DeserializationError
  retry_on_lock_conflict wait: 2.seconds, attempts: 3

  def perform(conversation)
    # Two resolves overnight schedule two jobs for the same opening time;
    # the lock plus the service's "already sent" check sends only one.
    with_lock("CSAT_SURVEY_LOCK::#{conversation.id}") do
      CsatSurveyService.new(conversation: conversation).perform
    end
  end
end
