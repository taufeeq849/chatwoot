require 'rails_helper'

shared_examples_for 'out_of_offisable' do
  let(:obj) { create(described_class.to_s.underscore, working_hours_enabled: true, out_of_office_message: 'Message') }

  it 'has after create callback' do
    expect(obj.working_hours.count).to eq(7)
  end

  it 'is working on monday 10am' do
    travel_to '26.10.2020 10:00'.to_datetime
    expect(obj.working_now?).to be true
  end

  it 'is out of office on sunday 1pm' do
    travel_to '01.11.2020 13:00'.to_datetime
    expect(obj.out_of_office?).to be true
  end

  describe '#next_opening_time' do
    it 'returns the next morning when closed in the evening' do
      from = Time.zone.parse('2020-10-26 18:00') # Monday
      expect(obj.next_opening_time(from)).to eq Time.zone.parse('2020-10-27 09:00')
    end

    it 'returns the same morning when called before opening' do
      from = Time.zone.parse('2020-10-27 07:00') # Tuesday
      expect(obj.next_opening_time(from)).to eq Time.zone.parse('2020-10-27 09:00')
    end

    it 'skips days that are closed all day' do
      from = Time.zone.parse('2020-10-31 12:00') # Saturday
      expect(obj.next_opening_time(from)).to eq Time.zone.parse('2020-11-02 09:00')
    end

    it 'uses the inbox timezone' do
      obj.update!(timezone: 'Asia/Kolkata') # UTC+05:30
      from = Time.zone.parse('2020-10-26 02:00 UTC') # Monday 07:30 in Kolkata
      expect(obj.next_opening_time(from)).to eq Time.zone.parse('2020-10-26 03:30 UTC')
    end

    it 'returns nil when working hours are off' do
      obj.update!(working_hours_enabled: false)
      expect(obj.next_opening_time).to be_nil
    end

    it 'returns nil when every day is closed' do
      obj.working_hours.update_all(closed_all_day: true) # rubocop:disable Rails/SkipsModelValidations
      expect(obj.reload.next_opening_time).to be_nil
    end
  end

  it 'updates the office hours via a hash' do
    obj.update_working_hours([{ 'day_of_week' => 1, 'open_hour' => 10, 'open_minutes' => 0,
                                'close_hour' => 17, 'close_minutes' => 0 }])
    expect(obj.reload.weekly_schedule.find { |schedule| schedule['day_of_week'] == 1 }['open_hour']).to eq 10
  end
end
