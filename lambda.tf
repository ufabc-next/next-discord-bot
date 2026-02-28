resource "aws_cloudwatch_log_group" "lambda_log" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "discord_ra_bot" {
  function_name = var.function_name

  runtime = "python3.14"
  handler = "lambda_function.lambda_handler"

  role        = aws_iam_role.lambda_role.arn
  timeout     = 5
  memory_size = 128

  package_type     = "Zip"
  architectures    = ["x86_64"]
  filename         = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)

  layers = [
    aws_lambda_layer_version.dependencies.arn
  ]

  ephemeral_storage {
    size = 512
  }

  tracing_config {
    mode = "PassThrough"
  }

  logging_config {
    log_format = "Text"
  }

  environment {
    variables = {
      API_URL            = var.api_url
      DISCORD_PUBLIC_KEY = var.discord_public_key
      DISCORD_BOT_TOKEN  = local.discord_bot_token_value
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda_log]
}