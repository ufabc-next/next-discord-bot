output "api_endpoint" {
  value = aws_apigatewayv2_api.discord_api.api_endpoint
}

output "discord_interactions_url" {
  value = "${aws_apigatewayv2_api.discord_api.api_endpoint}/discord-ra-bot"
}