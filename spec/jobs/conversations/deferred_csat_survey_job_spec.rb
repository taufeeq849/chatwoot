require 'rails_helper'

RSpec.describe Conversations::DeferredCsatSurveyJob do
  let(:conversation) { create(:conversation, status: :resolved) }
  let(:service) { instance_double(CsatSurveyService, perform: true) }

  before do
    allow(CsatSurveyService).to receive(:new).with(conversation: conversation).and_return(service)
  end

  it 'is queued on the low queue' do
    expect { described_class.perform_later(conversation) }
      .to have_enqueued_job(described_class).on_queue('low')
  end

  it 'runs the CSAT survey service for the conversation' do
    described_class.perform_now(conversation)

    expect(service).to have_received(:perform)
  end
end
