resource "local_file" "example" {
  filename = "${var.file_location}/${var.file_name}"
  content  = var.file_content
}