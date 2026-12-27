RSpec.describe HpcJob do
  let(:ems) { FactoryBot.create(:ems_hpc) }

  context "::Purging" do
    context ".purge_queue" do
      before do
        EvmSpecHelper.local_miq_server
      end
      let(:purge_time) { (Time.zone.now + 10).round }

      it "submits to the queue" do
        expect(described_class).to receive(:purge_date).and_return(purge_time)
        described_class.purge_timer

        q = MiqQueue.all
        expect(q.length).to eq(1)
        expect(q.first).to have_attributes(
          :class_name  => described_class.name,
          :method_name => "purge_by_date",
          :args        => [purge_time]
        )
      end
    end

    context ".purge_date" do
      it "uses the shorter job retention, not the one for queues and nodes" do
        stub_settings_merge(:hpc_entities => {:history => {:keep_archived_entities => "6.months", :keep_archived_jobs => "7.days"}})

        expect(described_class.purge_date).to be_within(1.minute).of("7.days".to_i_with_method.seconds.ago)
        expect(HpcNode.purge_date).to be_within(1.minute).of("6.months".to_i_with_method.seconds.ago)
        expect(HpcQueue.purge_date).to be_within(1.minute).of("6.months".to_i_with_method.seconds.ago)
      end
    end

    context ".purge" do
      let(:deleted_date) { 6.months.ago }

      before do
        @old_job        = FactoryBot.create(:hpc_job, :ext_management_system => ems, :deleted_on => deleted_date - 1.day)
        @purge_date_job = FactoryBot.create(:hpc_job, :ext_management_system => ems, :deleted_on => deleted_date)
        @new_job        = FactoryBot.create(:hpc_job, :ext_management_system => ems, :deleted_on => deleted_date + 1.day)
        @active_job     = FactoryBot.create(:hpc_job, :ext_management_system => ems)
      end

      def assert_unpurged_ids(unpurged_ids)
        expect(described_class.order(:id).pluck(:id)).to eq(Array(unpurged_ids).sort)
      end

      it "purge_date and older" do
        described_class.purge(deleted_date)
        assert_unpurged_ids([@new_job.id, @active_job.id])
      end

      it "with a window" do
        described_class.purge(deleted_date, 1)
        assert_unpurged_ids([@new_job.id, @active_job.id])
      end

      it "purges associated hpc_job_nodes" do
        node = FactoryBot.create(:hpc_node, :ext_management_system => ems)
        @old_job.hpc_nodes << node
        expect(HpcJobNode.where(:hpc_job_id => @old_job.id).count).to eq(1)

        described_class.purge(deleted_date)
        expect(HpcJobNode.where(:hpc_job_id => @old_job.id).count).to eq(0)
      end
    end
  end
end
