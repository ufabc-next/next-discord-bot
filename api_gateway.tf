resource "aws_apigatewayv2_api" "discord_api" {
  name          = var.api_name
  protocol_type = "HTTP"

  route_selection_expression = "$request.method $request.path"
}

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id = aws_apigatewayv2_api.discord_api.id

  integration_type   = "AWS_PROXY"
  integration_method = "POST"
  integration_uri    = aws_lambda_function.discord_ra_bot.invoke_arn

  payload_format_version = "2.0"
  timeout_milliseconds   = 30000
}

resource "aws_apigatewayv2_route" "route" {
  api_id = aws_apigatewayv2_api.discord_api.id

  route_key = var.route_key
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"

  authorization_type = "NONE"
  api_key_required   = false
}

resource "aws_apigatewayv2_stage" "stage" {
  api_id      = aws_apigatewayv2_api.discord_api.id
  name        = "default"
  auto_deploy = true

  default_route_settings {
    detailed_metrics_enabled = false
  }
}

resource "aws_lambda_permission" "allow_apigw" {
  statement_id  = "AllowAPIGatewayInvokeDiscordRaBot"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.discord_ra_bot.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.discord_api.execution_arn}/*/*"
}