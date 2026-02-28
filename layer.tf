resource "aws_lambda_layer_version" "dependencies" {
  layer_name          = "pynacl-requests-py314"
  filename            = var.layer_zip_path
  source_code_hash    = filebase64sha256(var.layer_zip_path)
  compatible_runtimes = ["python3.14"]
}