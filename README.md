# Oakwood-hotel-AGENT
Um agente de ia criado no Microsoft Foundry para ser um assistente de hotel responsável pelo atendimento aos clientes.
# 🏨 Hotel Info Agent (Azure AI Foundry)

![Status](https://img.shields.io/badge/status-concluído-success)
![Platform](https://img.shields.io/badge/Azure-AI%20Foundry-0078D4)
![Language](https://img.shields.io/badge/Python-3.10+-3776AB)
![License](https://img.shields.io/badge/license-MIT-green)

## 📌 Visão Geral do Projeto

O Oakwood-hotel-AGENT é um agente de IA conversacional desenvolvido no Azure AI Foundry para atuar como assistente virtual de hospitalidade. Seu objetivo é responder dúvidas frequentes de hóspedes em tempo real — como políticas de check-in/check-out, horários do restaurante, estacionamento e regras para pets — de forma rápida, precisa e cordial, reduzindo o tempo de espera na recepção.

Este projeto faz parte do meu portfólio de desenvolvimento de agentes de IA e documenta a arquitetura interna, os procedimentos de integração via API, a segurança de credenciais e o tratamento de erros em cenários reais de atendimento.

---

Estrutura do Repositório

hotel-info-agent/
├── src/
│   └── agent.py                # Código Python de integração com o Azure AI Foundry
├── docs/
│   ├── arquitetura.drawio      # Diagrama editável da arquitetura
│   ├── arquitetura.png         # Imagem do diagrama exportada
│   ├── api-docs.md             # Documentação detalhada dos endpoints
│   └── screenshots/            # Capturas de tela do agente no Playground
├── tests/
│   └── test_agent.py           # Testes de cenários de rotina e de borda
├── .env.example                # Modelo de variáveis de ambiente (sem chaves reais)
├── requirements.txt            # Dependências do projeto
└── README.md                   # Documentação principal

---

Arquitetura e Fluxo Interno

O agente opera seguindo o ciclo Percepção → Raciocínio → Ação:

1. Percepção: A entrada do usuário é recebida no campo `content` da requisição.
2. Raciocínio: O Azure AI Foundry processa a mensagem por meio da chamada `create_and_process`, consultando as instruções do sistema e o modelo configurado.
3. Ação: A resposta final gerada é recuperada em formato JSON via `messages.list` e exibida ao hóspede.

Como Configurar e Instalar

Pré-requisitos
- Python 3.10 ou superior
- Conta ativa no Azure com acesso ao Azure AI Foundry
- Azure CLI instalado (para autenticação local com `DefaultAzureCredential`)

Passo a passo

1. Clone o repositório:
   ```bash
   git clone [https://github.com/SEU_USUARIO/hotel-info-agent.git](https://github.com/SEU_USUARIO/hotel-info-agent.git)
   cd hotel-info-agent
   ```

2. Crie e ative um ambiente virtual:
   ```bash
   python -m venv .venv
   source .venv/bin/activate  # No Windows: .venv\Scripts\activate
   ```

3. Instale as dependências:
   ```bash
   pip install -r requirements.txt
   ```

4. Configure as variáveis de ambiente copiando o arquivo de exemplo:
   ```bash
   cp .env.example .env
   ```
   Preencha com a URL do seu endpoint (nunca suba chaves reais para o GitHub):
   ```env
   PROJECT_ENDPOINT=[https://seu-projeto.services.ai.azure.com/api/projects/seu-agente](https://seu-projeto.services.ai.azure.com/api/projects/seu-agente)
   AGENT_ID=seu-agent-id
   ```

5. Autentique-se com segurança via Azure CLI (ou utilize o Azure Key Vault em produção):
   ```bash
   az login
   ```

---

Exemplo de Uso

Executando o agente via Python
```bash
python src/agent.py
```

Exemplo de Requisição e Resposta (JSON)

Requisição (`POST /api/query`):
```json
{
  "role": "user",
  "content": "Qual é o horário do café da manhã e vocês aceitam pets?"
}
```

Resposta (`200 OK`):
```json
{
  "role": "assistant",
  "content": "O café da manhã é servido diariamente das 6h30 às 10h30 no restaurante do térreo. Sim, aceitamos pets de pequeno porte mediante taxa adicional de limpeza. Precisa de mais alguma informação?"
}
```

---

Guia de Configuração (Parâmetros)

| Parâmetro | Valor Usado | Descrição Simples |
| :--- | :--- | :--- |
| `temperature` | `0.3` | Controla o quão criativas ou conservadoras são as respostas. Valores baixos garantem respostas mais objetivas e fiéis às regras do hotel. |
| `top-p` | `0.9` | Controla a variedade de palavras consideradas pelo modelo ao gerar uma resposta. |
| `max_tokens` | `500` | Limita o tamanho máximo da resposta para manter o atendimento direto e econômico. |

---

Demonstração

- Vídeo Demo (até 2 min): [Assista aqui (com legendas)](LINK_DO_VIDEO) — mostra o agente respondendo perguntas típicas de hóspedes e um tour pelo repositório.
- Screenshots do Playground:

![Hóspede perguntando sobre horário de check-in](docs/screenshots/demo-checkin.png)
*Alt text: Tela do Playground do Azure AI Foundry exibindo o agente respondendo sobre o horário de check-in e guarda-bagagem.*

---

Histórias de Usuário

> Sara (hóspede a lazer): Usa o chatbot do hotel no celular para confirmar se pode levar seu cachorro e qual é o horário do restaurante à noite — sem precisar ligar na recepção ou esperar na fila de atendimento.

> Carlos (viajante a negócios): Chega tarde ao hotel e pergunta rapidamente pelo chat sobre estacionamento e Wi-Fi corporativo, recebendo instruções claras em poucos segundos.

---

Tratamento de Erros

- `401 Unauthorized`: Verifica se a sessão do `az login` expirou ou se a credencial no Azure Key Vault está correta.
- `400 Bad Request`: Valida o formato JSON e impede o envio de entradas vazias.
- `Timeout` / `503`: Aplica nova tentativa automática (*retry*) e, se persistir, orienta o hóspede a falar com a recepção humana.

---

Reflexão e Lições Aprendidas

- O que funcionou bem: A configuração de instruções claras no Playground e o uso de `temperature` baixa tornaram as respostas muito consistentes.
- Desafios enfrentados: A autenticação segura com `DefaultAzureCredential` em vez de colar chaves fixas no código exigiu alguns testes iniciais.
- O que faria diferente: Na próxima iteração, integraria uma base de conhecimento dinâmica (RAG) para atualizar promoções e cardápios do restaurante em tempo real.

---

Contribuição

Contribuições são bem-vindas! Para sugerir melhorias:
1. Faça um *fork* do projeto.
2. Crie uma branch para sua melhoria (`git checkout -b feature/nova-funcionalidade`).
3. Faça commit das alterações (`git commit -m 'Adiciona nova funcionalidade'`).
4. Abra um *Pull Request*.

---

Licença

Este projeto está licenciado sob a licença MIT — consulte o arquivo [LICENSE](LICENSE) para mais detalhes.
