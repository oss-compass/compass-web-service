class AddVersionNumberToTpcSoftwareOtherReports < ActiveRecord::Migration[7.1]
  def change
    add_column :tpc_software_other_reports, :version_number, :string
    add_index :tpc_software_other_reports, [:subject_id, :code_url, :version_number],
              name: 'idx_other_reports_on_subject_code_url_version'
  end
end
