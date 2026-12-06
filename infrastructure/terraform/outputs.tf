output "created_file_path" {
  description = "Location of the generated file"
  value       = local_file.example.filename
}

output "created_file_content" {
  description = "Content of the file generated"
  value       = local_file.example.content
}

output "module_file_path" {
  description = "Location of the file created by the example module"
  value       = {
    for name, instance in module.example_file :
    name => instance.created_file_path
  }
}