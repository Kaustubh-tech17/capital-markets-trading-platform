{{- define "trading-service.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "trading-service.fullname" -}}
{{- printf "%s" (include "trading-service.name" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
