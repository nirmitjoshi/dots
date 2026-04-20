#!/usr/bin/env bash

trim_value() {
  local value="$1"
  # Remove CR/LF and trim leading/trailing whitespace.
  value="${value//$'\r'/}"
  value="${value//$'\n'/}"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

prompt_default() {
  local prompt="$1"
  local def="$2"
  local reply
  read -r -p "$prompt [$def]: " reply
  reply="$(trim_value "$reply")"
  if [[ -z "$reply" ]]; then
    reply="$(trim_value "$def")"
  fi
  printf '%s' "$reply"
}

prompt_required() {
  local prompt="$1"
  local reply
  while true; do
    read -r -p "$prompt: " reply
    reply="$(trim_value "$reply")"
    if [[ -n "$reply" ]]; then
      printf '%s' "$reply"
      return 0
    fi
    echo "This value is required." >&2
  done
}

prompt_required_int() {
  local prompt="$1"
  local value
  while true; do
    read -r -p "$prompt: " value
    if [[ "$value" =~ ^[0-9]+$ ]] && [[ "$value" -gt 0 ]]; then
      printf '%s' "$value"
      return 0
    fi
    echo "Please enter a positive integer." >&2
  done
}

prompt_password_pair() {
  local label="$1"
  local p1 p2
  while true; do
    read -r -s -p "Enter $label: " p1
    echo >&2
    read -r -s -p "Confirm $label: " p2
    echo >&2
    p1="$(trim_value "$p1")"
    p2="$(trim_value "$p2")"
    if [[ -n "$p1" && "$p1" == "$p2" ]]; then
      printf '%s' "$p1"
      return 0
    fi
    echo "Passwords do not match or are empty. Try again." >&2
  done
}
