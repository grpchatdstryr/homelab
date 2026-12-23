{{- define "app.labels" -}}
app.kubernetes.io/name: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
homelab/app: {{ .Release.Name }}
{{- end }}

{{/* "yes" when the app keeps data that belongs in a backup */}}
{{- define "app.hasBackup" -}}
{{- range .Values.storage }}{{ if and (not .hostPath) (ne (toString .backup) "false") }}yes{{ end }}{{ end -}}
{{- end }}

{{/* "yes" when the app keeps any data on the server's disk */}}
{{- define "app.hasDisk" -}}
{{- range .Values.storage }}{{ if not .hostPath }}yes{{ end }}{{ end -}}
{{- end }}

{{- define "app.security" -}}
allowPrivilegeEscalation: false
{{- if .user }}
runAsNonRoot: true
runAsUser: {{ int .user }}
runAsGroup: {{ int .user }}
capabilities:
  drop: [ALL]
{{- end }}
{{- end }}

{{- define "app.probe" -}}
{{- if .health }}
httpGet:
  path: {{ .health }}
  port: {{ .port }}
{{- else }}
tcpSocket:
  port: {{ .port }}
{{- end }}
timeoutSeconds: 5
{{- end }}

{{- define "app.resources" -}}
requests:
  cpu: 10m
  memory: {{ .memory }}
{{- if .memoryLimit }}
limits:
  memory: {{ .memoryLimit }}
{{- end }}
{{- end }}
