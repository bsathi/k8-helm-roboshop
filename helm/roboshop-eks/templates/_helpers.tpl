{{- define "roboshop.fullname" -}}
{{- printf "%s" .Release.Name -}}
{{- end -}}

{{- define "roboshop.projectName" -}}
{{- .Values.projectName | default "roboshop" -}}
{{- end -}}

{{- define "roboshop.namespace" -}}
{{- .Release.Namespace -}}
{{- end -}}
