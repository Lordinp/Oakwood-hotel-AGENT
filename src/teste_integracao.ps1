# Teste de integracao via API (Modulo 4 - Ativ 02) e geracao do "Agent Integration Guide".
# Uso no terminal do VS Code (PowerShell):   .\teste_integracao.ps1
# Nao precisa instalar nada. A chave NUNCA vai para o relatorio (aparece mascarada).
#
# Testes: T1 GET modelos (rotina) | T2 POST pergunta normal (rotina)
#         T3 POST mensagem vazia (borda) | T4 POST com chave errada (erro 401)

param(
    [string]$Nome,
    [string]$Endpoint,
    [string]$Deployment
)

try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

if (-not $Nome)       { $Nome = Read-Host "Nome do aluno" }
if (-not $Endpoint)   { $Endpoint = Read-Host "Endpoint (ex.: https://meu-recurso.openai.azure.com)" }
if (-not $Deployment) { $Deployment = Read-Host "Nome do deployment (ex.: gpt-4o-mini)" }
$Endpoint = $Endpoint.Trim().TrimEnd('/')
$Deployment = $Deployment.Trim()

if ($env:FOUNDRY_API_KEY) {
    $Chave = $env:FOUNDRY_API_KEY.Trim()
} else {
    $sec = Read-Host "API key (nao aparece ao digitar)" -AsSecureString
    $Chave = ([System.Net.NetworkCredential]::new('', $sec)).Password.Trim()
}

if (-not $Endpoint.StartsWith("https://")) { Write-Host "ATENCAO: o endpoint deve comecar com https://" -ForegroundColor Yellow }
if ($Chave -match '\s') { Write-Host "ATENCAO: a chave tem espacos no meio; confira a copia." -ForegroundColor Yellow }

function Get-Mascara([string]$k) {
    if ($k.Length -le 8) { return "****" }
    return $k.Substring(0, 4) + "****" + $k.Substring($k.Length - 4)
}

function Invoke-Teste {
    param([string]$Metodo, [string]$Url, [string]$Key, $Corpo)
    $headers = @{ "api-key" = $Key }
    $inicio = Get-Date
    $status = $null; $texto = ""
    try {
        $req = @{ Uri = $Url; Method = $Metodo; Headers = $headers; UseBasicParsing = $true; TimeoutSec = 30 }
        if ($null -ne $Corpo) {
            $req.Body = [System.Text.Encoding]::UTF8.GetBytes(($Corpo | ConvertTo-Json -Depth 6 -Compress))
            $req.ContentType = "application/json"
        }
        $r = Invoke-WebRequest @req
        $status = [int]$r.StatusCode
        $texto = [System.Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    } catch {
        $resp = $_.Exception.Response
        if ($resp) {
            $status = [int]$resp.StatusCode
            if ($_.ErrorDetails -and $_.ErrorDetails.Message) {
                $texto = $_.ErrorDetails.Message
            } else {
                try { $texto = (New-Object System.IO.StreamReader($resp.GetResponseStream())).ReadToEnd() } catch { $texto = $_.Exception.Message }
            }
        } else {
            $texto = $_.Exception.Message
        }
    }
    $tempo = ((Get-Date) - $inicio).TotalSeconds
    return [pscustomobject]@{ Status = $status; Tempo = $tempo; Texto = $texto }
}

function Get-Resumo([string]$texto) {
    if ($Chave) { $texto = $texto.Replace($Chave, "[CHAVE OCULTA]") }
    try {
        $j = $texto | ConvertFrom-Json
        if ($j.choices) { $t = [string]$j.choices[0].message.content; return $t.Substring(0, [Math]::Min(300, $t.Length)) }
        if ($j.error)   { $t = "ERRO: " + [string]$j.error.message; return $t.Substring(0, [Math]::Min(300, $t.Length)) }
        if ($j.data)    { return "$(@($j.data).Count) itens retornados" }
    } catch {}
    $t = ($texto -replace "[\r\n]+", " ")
    return $t.Substring(0, [Math]::Min(300, $t.Length))
}

$urlModelos = "$Endpoint/openai/v1/models"
$urlChat = "$Endpoint/openai/v1/chat/completions"
function Msg([string]$t) { return @{ model = $Deployment; messages = @(@{ role = "user"; content = $t }); max_tokens = 80 } }

$testes = @(
    @{ Cod = "T1"; Tipo = "Rotina"; Desc = "GET lista de modelos";   M = "GET";  U = $urlModelos; K = $Chave; B = $null },
    @{ Cod = "T2"; Tipo = "Rotina"; Desc = "POST pergunta normal";    M = "POST"; U = $urlChat; K = $Chave; B = (Msg "Que horas e o check-out do hotel?") },
    @{ Cod = "T3"; Tipo = "Borda";  Desc = "POST mensagem vazia";     M = "POST"; U = $urlChat; K = $Chave; B = (Msg "") },
    @{ Cod = "T4"; Tipo = "Erro";   Desc = "POST com chave errada";   M = "POST"; U = $urlChat; K = "chave-errada-de-proposito"; B = (Msg "Ola") }
)

$resultados = @()
foreach ($t in $testes) {
    Write-Host "Executando $($t.Cod) - $($t.Desc) ..."
    $r = Invoke-Teste -Metodo $t.M -Url $t.U -Key $t.K -Corpo $t.B
    Write-Host ("   status={0}  tempo={1:N2}s" -f $r.Status, $r.Tempo)
    $resultados += [pscustomobject]@{ Cod = $t.Cod; Tipo = $t.Tipo; Desc = $t.Desc; Status = $r.Status; Tempo = $r.Tempo; Resumo = (Get-Resumo $r.Texto) }
}

$dicas = @{
    401 = "Unauthorized: verifique a API key (espacos extras? chave de outro recurso?)."
    403 = "Forbidden: o usuario/chave nao tem permissao neste recurso."
    404 = "Not Found: confira endpoint, nome do deployment e o caminho da URL."
    400 = "Bad Request: confira o formato do JSON enviado."
    429 = "Too Many Requests: cota excedida; espere e tente de novo."
}

$L = New-Object System.Collections.Generic.List[string]
$L.Add("# Agent Integration Guide - $Nome"); $L.Add("")
$L.Add("Gerado em " + (Get-Date -Format "dd/MM/yyyy HH:mm")); $L.Add("")
$L.Add("## Proposito"); $L.Add("")
$L.Add("- **Endpoint**: endereco web do recurso que recebe as requisicoes da aplicacao.")
$L.Add("- **API key**: segredo que autoriza o acesso (nunca publicar). Usada neste teste: ``$(Get-Mascara $Chave)``.")
$L.Add("- **Deployment**: nome do modelo implantado: ``$Deployment``."); $L.Add("")
$L.Add("## Resultados dos testes"); $L.Add("")
$L.Add("| Teste | Tipo | Descricao | Status HTTP | Tempo (s) | Resumo da resposta |")
$L.Add("|---|---|---|---|---|---|")
foreach ($r in $resultados) {
    $L.Add(("| {0} | {1} | {2} | {3} | {4:N2} | {5} |" -f $r.Cod, $r.Tipo, $r.Desc, $r.Status, $r.Tempo, ($r.Resumo -replace '\|', '/')))
}
$L.Add(""); $L.Add("## Erros comuns e correcoes"); $L.Add("")
foreach ($st in ($resultados | Where-Object { $_.Status -and $_.Status -ge 400 } | ForEach-Object { $_.Status } | Sort-Object -Unique)) {
    $d = $dicas[[int]$st]; if (-not $d) { $d = "Consulte a mensagem de erro acima." }
    $L.Add("- **$st** - $d")
}
if ($resultados | Where-Object { -not $_.Status }) { $L.Add("- **Sem resposta** - Timeout ou endpoint invalido: confira a URL e a conexao de rede.") }
$L.Add("- Chave copiada com espacos extras ou cabecalho ausente.")
$L.Add(""); $L.Add("## Exemplo de codigo (PowerShell)"); $L.Add("")
$L.Add('```powershell')
$L.Add('$url = "https://SEU-ENDPOINT/openai/v1/chat/completions"')
$L.Add('$corpo = @{ model = "SEU-DEPLOYMENT"; messages = @(@{ role = "user"; content = "Ola, agente!" }) } | ConvertTo-Json -Depth 5')
$L.Add('Invoke-RestMethod -Uri $url -Method Post -Headers @{ "api-key" = "SUA_CHAVE" } -ContentType "application/json" -Body $corpo')
$L.Add('```')
$L.Add(""); $L.Add("## Diagrama de fluxo de dados"); $L.Add("")
$L.Add('```')
$L.Add("Usuario -> Aplicacao -> (chama o endpoint com a API key) -> Modelo/Agente de IA")
$L.Add("                    <------------------ resposta ------------------")
$L.Add('```')
$L.Add(""); $L.Add("## Estrategia de gestao de erros (preencha)"); $L.Add("")
$L.Add("- Quando repetir a requisicao (timeout, 429)?"); $L.Add("- Quando alertar a equipe (401, 403)?"); $L.Add("- Que mensagem mostrar ao usuario final?")

$seguro = $Nome -replace '[^A-Za-z0-9_-]+', '_'
$arquivo = Join-Path (Get-Location) "Agent_Integration_Guide_$seguro.md"
[System.IO.File]::WriteAllLines($arquivo, $L, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "`nRelatorio salvo em: $arquivo" -ForegroundColor Green
Write-Host "Confira se a chave real nao aparece no arquivo antes de entregar."
