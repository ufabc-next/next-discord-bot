provider "aws" {
  region = "sa-east-1"
}

# (Opcional, mas comum em empresa) Criar o log group explicitamente
resource "aws_cloudwatch_log_group" "lambda_log" {
  name              = "/aws/lambda/discord-ra-bot"
  retention_in_days = 14
}

resource "aws_iam_role" "lambda_role" {
  name = "discord-ra-bot-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_lambda_layer_version" "dependencies" {
  layer_name          = "pynacl-requests-py314"
  filename            = "pynacl-requests-py314.zip"
  source_code_hash    = filebase64sha256("pynacl-requests-py314.zip")
  compatible_runtimes = ["python3.14"]
}

resource "aws_lambda_function" "discord_ra_bot" {
  function_name = "discord-ra-bot"
  runtime       = "python3.14"
  handler       = "lambda_function.lambda_handler"

  role        = aws_iam_role.lambda_role.arn
  timeout     = 5
  memory_size = 128

  package_type     = "Zip"
  architectures    = ["x86_64"]
  filename         = "lambda.zip"
  source_code_hash = filebase64sha256("lambda.zip")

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
      DISCORD_BOT_TOKEN  = var.discord_bot_token
    }
  }

  # Garante que o log group exista antes (se você criar ele)
  depends_on = [aws_cloudwatch_log_group.lambda_log]
}