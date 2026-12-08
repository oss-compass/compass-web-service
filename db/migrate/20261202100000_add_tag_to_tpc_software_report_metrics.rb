class AddTagToTpcSoftwareReportMetrics < ActiveRecord::Migration[7.1]
  def change
    add_column :tpc_software_report_metrics, :tag, :string
    add_index :tpc_software_report_metrics, [:tpc_software_report_id, :tpc_software_report_type, :tag],
              name: 'idx_tpc_report_metrics_on_report_and_tag'
  end
end
