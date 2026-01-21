Write-Host "=== Gerador de YAML MQTT ==="
Write-Host ""

$Ambiente = Read-Host "Nome do ambiente (ex: Sala)"
$ZbBridge = Read-Host "Nome do ZbBridge (ex: tasmota_CAC6D4)"
$ZbName   = Read-Host "ZbName / ID logico do dispositivo (ex: kp1)"
$Teclas   = Read-Host "Numero de teclas"

# valida numero de teclas
if ($Teclas -notin @("1","2","3","4","5","6")) {
    Write-Host "ERRO: Numero de teclas invalido."
    exit 1
}

$AmbienteLower = $Ambiente.ToLower()
$Arquivo = "safira_$AmbienteLower.yaml"

Write-Host ""
Write-Host "Gerando package: $Arquivo"
Write-Host ""

$yaml = @"
###############################################################################
# Ambiente : $Ambiente
# ZbBridge : $ZbBridge
# ZbName   : $ZbName
# Teclas   : $Teclas
###############################################################################

mqtt:
  switch:

"@

for ($i = 1; $i -le [int]$Teclas; $i++) {
$yaml += @"
    - name: "Safira $Ambiente Tecla $i"
      unique_id: zigbee_safira_${AmbienteLower}_${ZbName}_ep$i

      state_topic: "tele/$ZbBridge/SENSOR"
      command_topic: "cmnd/$ZbBridge/ZbSend"

      availability_topic: "tele/$ZbBridge/LWT"
      payload_available: "Online"
      payload_not_available: "Offline"

      payload_on: '{"Device":"$ZbName","Endpoint":$i,"Send":{"Power":1}}'
      payload_off: '{"Device":"$ZbName","Endpoint":$i,"Send":{"Power":0}}'

      state_on: 1
      state_off: 0
      qos: 1

      value_template: >
        {% set zb = value_json.ZbReceived["$ZbName"] %}
        {% if zb.Endpoint == $i %}
          {{ zb.Power }}
        {% endif %}

"@
}

$yaml += @"
  sensor:
    - name: "Safira $Ambiente LQI"
      unique_id: zigbee_safira_${AmbienteLower}_${ZbName}_lqi
      state_topic: "tele/$ZbBridge/SENSOR"
      value_template: >
        {% if value_json.ZbReceived is defined %}
          {{ value_json.ZbReceived["$ZbName"].LinkQuality }}
        {% endif %}
      unit_of_measurement: "lqi"
"@

$yaml | Set-Content -Path $Arquivo -Encoding UTF8

