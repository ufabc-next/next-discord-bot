## Deploy

### Pré-requisitos
- Terraform >= 1.5
- AWS credentials apontando para a conta/role da empresa
- artifacts/lambda.zip e artifacts/pynacl-requests-py314.zip

### Variáveis obrigatórias
- api_url
- discord_public_key
- discord_bot_token

### Exemplo (Secrets Manager)
export TF_VAR_api_url="https://api.v2.ufabcnext.com/users/validate/"
export TF_VAR_discord_public_key="..."
export TF_VAR_discord_bot_token_secret_arn="arn:aws:secretsmanager:..."

terraform init
terraform apply

### Endpoint no Discord
Use o output `discord_interactions_url`.