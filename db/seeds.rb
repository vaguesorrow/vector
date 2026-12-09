ApplicationRecord.transaction do
  hse = University.find_or_create_by!(name: "НИУ ВШЭ") do |university|
    university.admissions_url = "https://ba.hse.ru/"
  end
  mipt = University.find_or_create_by!(name: "МФТИ") do |university|
    university.admissions_url = "https://pk.mipt.ru/"
  end

  mom, exams, phystech = [ "МОМ", "Вступительные", "Олимпиада Физтех" ].map do |name|
    AdmissionMethod.find_or_create_by!(name: name)
  end

  # Catalog entries for the 2027 cycle. Dates and conditions belong to the individual options.
  %w[Дизайн ПМИ].each do |name|
    program = hse.programs.find_or_create_by!(name: name)
    [ mom, exams ].each do |method|
      program.admission_options.find_or_create_by!(admission_method: method, admission_year: 2027)
    end
  end

  mipt.programs.find_or_create_by!(name: "ПМИ").admission_options
    .find_or_create_by!(admission_method: phystech, admission_year: 2027)
end
