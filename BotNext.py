import discord
from discord import app_commands
from discord.ext import commands
import os
import requests
from dotenv import load_dotenv

load_dotenv()
TOKEN = os.getenv("TOKEN")
API_URL = os.getenv("API_URL")

class MeuBot(commands.Bot):
    def __init__(self):
        intents = discord.Intents.default()
        super().__init__(command_prefix="!", intents=intents)

    async def setup_hook(self):
        self.tree.add_command(enviar_ra)
        await self.tree.sync(guild=discord.Object(id=1219845424169353276))

bot = MeuBot()

@app_commands.command(name="enviar_ra", description="Verficar RA no Next")
@app_commands.describe(ra="Número do RA (registro do aluno)")
async def enviar_ra(interaction: discord.Interaction, ra: str):
    await interaction.response.defer(thinking=True, ephemeral=True)
    try:
        resposta = requests.get(API_URL+ra)
        if resposta.status_code == 200:
            dados = resposta.json()
            if dados.get("active") == True and dados.get("confirmed") == True:
                cargo = interaction.guild.get_role(1235047378327703562)
                membro = interaction.user
                await membro.add_roles(cargo)
                resultado = resposta.json().get("mensagem", "✅ RA verificado com sucesso e cargo atribuído!")
            else:
                resultado = "❌ RA não está ativo ou confirmado no Next."
        else:
            resultado = f"❌ Erro ao enviar RA, porfavor verifique o número: {ra}"
    except Exception as e:
        resultado = f"❌ Erro de conexão com a API: {str(e)}"

    await interaction.followup.send(content=resultado, ephemeral=True)

@bot.event
async def on_ready():
    print(f"🤖 Bot logado como {bot.user}")

bot.run(TOKEN)