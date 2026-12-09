class CreateAdmissionRoutes < ActiveRecord::Migration[8.1]
  def change
    create_table :universities do |t|
      t.string :name, null: false
      t.string :admissions_url, null: false
      t.timestamps
    end

    create_table :programs do |t|
      t.references :university, null: false, foreign_key: true
      t.string :name, null: false
      t.string :code
      t.timestamps
    end

    create_table :admission_methods do |t|
      t.string :name, null: false
      t.index :name, unique: true
      t.timestamps
    end

    create_table :admission_options do |t|
      t.references :program, null: false, foreign_key: true
      t.references :admission_method, null: false, foreign_key: true
      t.integer :admission_year, null: false
      t.text :conditions
      t.timestamps
    end

    create_table :admission_steps do |t|
      t.references :admission_option, null: false, foreign_key: true
      t.string :name, null: false
      t.text :instruction, null: false
      t.integer :position, null: false
      t.date :opens_on
      t.date :due_on
      t.string :source_url, null: false
      t.date :verified_on, null: false
      t.check_constraint "opens_on IS NULL OR due_on IS NULL OR due_on >= opens_on",
        name: "admission_steps_date_order"
      t.timestamps
    end

    create_table :admission_checklist_items do |t|
      t.references :admission_step, null: false, foreign_key: true
      t.text :body, null: false
      t.integer :position, null: false
      t.timestamps
    end

    create_table :admission_routes do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :admission_option, null: false, foreign_key: true
      t.index %i[user_id admission_option_id], unique: true
      t.timestamps
    end

    create_table :admission_checklist_completions do |t|
      t.references :admission_route, null: false, foreign_key: true, index: false
      t.references :admission_checklist_item, null: false, foreign_key: true
      t.index %i[admission_route_id admission_checklist_item_id], unique: true
      t.timestamps
    end
  end
end
