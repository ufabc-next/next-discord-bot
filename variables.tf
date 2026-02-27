variable "aws_region" {
  type    = string
  default = "sa-east-1"
}

variable "function_name" {
  type    = string
  default = "discord-ra-bot"
}

variable "api_name" {
  type    = string
  default = "discord-ra-bot-API"
}

variable "route_key" {
  type    = string
  default = "POST /discord-ra-bot"
}

variable "api_url" {
  type = string
}

variable "discord_public_key" {
  type      = string
  sensitive = true
}

# Opção simples (sem Secrets Manager)
variable "discord_bot_token" {
  type      = string
  sensitive = true
  default   = null
}

variable "lambda_zip_path" {
  type    = string
  default = "./artifacts/lambda.zip"
}

variable "layer_zip_path" {
  type    = string
  default = "./artifacts/pynacl-requests-py314.zip"
}

variable "log_retention_days" {
  type    = number
  default = 14
}