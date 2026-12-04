require 'rails_helper'

RSpec.describe Conversations::DeferredCsatSurveyJob do
  let(:inbox) { create(:inbox, csat_survey_enabled: true) }
  let(:conversation) { create(:conversation, inbox: inbox, status: :resolved) }

  it 'sends the survey for a conversation that is still resolved' do
    expect { described_class.perform_now(conversation) }
      .to change { conversation.messages.where(content_type: :input_csat).count }.by(1)
  end

  it 'sends nothing when the conversation was reopened in the meantime' do
    conversation.update!(status: :open)

    expect { described_class.perform_now(conversation) }
      .not_to(change { conversation.messages.where(content_type: :input_csat).count })
  end
end
