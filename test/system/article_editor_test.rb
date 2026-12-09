require "application_system_test_case"

class ArticleEditorSystemTest < ApplicationSystemTestCase
  setup do
    @admin = User.create!(email: "article-editor-system@example.test", display_name: "Редактор", role: :admin,
      password: "password123")
    sign_in_through_browser(@admin)
  end

  test "saving an edited image-only article keeps its image in the editor and preview" do
    article = @admin.articles.create!(title: "Иллюстрация", body: '<p><img src="/icon.svg"></p>', body_format: "html")
    edit_path = edit_admin_article_path(article)
    visit edit_path
    assert_selector ".ql-editor img[src='/icon.svg']"

    edit_in_quill("quill.deleteText(0, 1, 'user'); quill.insertEmbed(0, 'image', '/icon.png', 'user')")
    click_button "сохранить черновик"
    assert_text "изменения сохранены."
    assert_includes article.reload.body, '<img src="/icon.png">'
    assert_selector ".ql-editor img[src='/icon.png']"

    visit edit_path
    assert_selector ".ql-editor img[src='/icon.png']"
    preview = window_opened_by { click_button "превью" }
    within_window(preview) do
      assert_selector ".admin-preview__body img[src='/icon.png']"
    end
  end

  test "the editor rejects an empty body and accepts text with an image" do
    visit new_admin_article_path
    fill_in "заголовок", with: "Новая статья"
    select "Редактор (article-editor-system@example.test)", from: "автор"
    assert_selector ".ql-editor"
    edit_in_quill("quill.insertText(0, 'текст', 'user'); quill.deleteText(0, 5, 'user')")
    assert_no_difference "Article.count" do
      click_button "сохранить черновик"
      assert_selector "[role=alert]", text: "не удалось сохранить"
    end

    edit_in_quill("quill.insertText(0, 'Подпись', 'user'); quill.insertEmbed(7, 'image', '/icon.svg', 'user')")
    click_button "сохранить черновик"
    assert_text "изменения сохранены."
    body = @admin.articles.find_by!(title: "Новая статья").body
    assert_includes body, "Подпись"
    assert_includes body, '<img src="/icon.svg">'
  end

  private

  def edit_in_quill(script)
    assert_selector ".ql-editor"
    execute_script("const quill = window.Quill.find(document.querySelector('.ql-container')); #{script}")
  end
end
