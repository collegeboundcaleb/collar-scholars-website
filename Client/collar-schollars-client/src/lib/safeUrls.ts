export function safeHttpUrl(value: unknown): string | null {
  if (typeof value !== 'string') return null

  const trimmed = value.trim()
  if (!trimmed) return null

  try {
    const url = new URL(trimmed)
    if (
      !['http:', 'https:'].includes(url.protocol) ||
      !url.hostname ||
      url.username ||
      url.password
    ) {
      return null
    }
    return url.href
  } catch {
    return null
  }
}

export function requireSafeHttpUrl(value: unknown, label: string): string | null {
  if (typeof value === 'string' && !value.trim()) return null
  if (value === null || value === undefined) return null

  const url = safeHttpUrl(value)
  if (!url) {
    throw new Error(`${label} must be a valid HTTP or HTTPS URL without embedded credentials.`)
  }
  return url
}
