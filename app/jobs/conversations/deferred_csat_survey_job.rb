# Sends a CSAT survey that was held back because the conversation was
# resolved outside the inbox's working hours. CsatSurveyService re-runs every
# check (still resolved, not already sent, survey rules), so a conversation
# reopened in the meantime gets no survey. If the inbox is closed again when
# this runs (worker backlog, hours changed), the service holds it once more.
class Conversations::DeferredCsatSurveyJob < MutexApplicationJob
  queue_as :low
  retry_on_lock_conflict wait: 2.seconds, attempts: 3

  def perform(conversation)
    # Two overnight resolves queue two jobs for the same opening time; the lock
    # plus the "already sent" check sends one. The timeout covers the template
    # API calls made before the survey message is saved.
    key = format(::Redis::Alfred::CSAT_SURVEY_MUTEX, conversation_id: conversation.id)
    with_lock(key, 30.seconds) do
      CsatSurveyService.new(conversation: conversation).perform
    end
  end
end
