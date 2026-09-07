{{- define "postgresql.clusterName" -}}
{{- printf "%s-postgresql" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "postgresql.databaseName" -}}
{{- default .Release.Name .Values.database | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "postgresql.image" -}}
{{- $images := dict
  "16" "ghcr.io/cloudnative-pg/postgresql:16.11-standard-bookworm"
  "17" "ghcr.io/cloudnative-pg/postgresql:17.7-standard-bookworm"
-}}
{{- $version := toString .Values.version -}}
{{- $image := index $images $version -}}
{{- if not $image -}}
{{- fail (printf "unsupported PostgreSQL major version %q; supported versions: 16, 17" $version) -}}
{{- end -}}
{{- $image -}}
{{- end -}}
