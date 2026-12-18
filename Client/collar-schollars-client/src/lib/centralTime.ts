function getCentralParts(date: Date) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/Chicago',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).formatToParts(date)
  const get = (type: string) => {
    const value = parts.find((part) => part.type === type)?.value
    if (!value) throw new Error('Could not format the Central Time value.')
    return Number(value)
  }
  return {
    year: get('year'),
    month: get('month'),
    day: get('day'),
    hour: get('hour'),
    minute: get('minute'),
  }
}

export function getCentralDateKey(dateTime: string) {
  const { year, month, day } = getCentralParts(new Date(dateTime))
  const pad = (value: number) => String(value).padStart(2, '0')
  return `${year}-${pad(month)}-${pad(day)}`
}

export function toLocalDateTime(dateTime: string) {
  const values = getCentralParts(new Date(dateTime))
  const pad = (value: number) => String(value).padStart(2, '0')
  return `${values.year}-${pad(values.month)}-${pad(values.day)}T${pad(values.hour)}:${pad(values.minute)}`
}

export function fromLocalDateTime(dateTime: string) {
  const match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$/.exec(dateTime)
  if (!match) throw new Error('Enter a valid Central Time start and end.')
  const [, yearText, monthText, dayText, hourText, minuteText] = match
  const wanted = {
    year: Number(yearText),
    month: Number(monthText),
    day: Number(dayText),
    hour: Number(hourText),
    minute: Number(minuteText),
  }
  const wallClockAsUtc = Date.UTC(
    wanted.year,
    wanted.month - 1,
    wanted.day,
    wanted.hour,
    wanted.minute,
  )
  const values = getCentralParts(new Date(wallClockAsUtc))
  const offset =
    Date.UTC(values.year, values.month - 1, values.day, values.hour, values.minute) - wallClockAsUtc
  const instant = new Date(wallClockAsUtc - offset)
  const actual = getCentralParts(instant)
  if (
    actual.year !== wanted.year ||
    actual.month !== wanted.month ||
    actual.day !== wanted.day ||
    actual.hour !== wanted.hour ||
    actual.minute !== wanted.minute
  ) {
    throw new Error('That Central Time does not exist because of the daylight-saving clock change.')
  }
  return instant.toISOString()
}

export function hasQuarterHourPrecision(value: string) {
  const minute = Number(value.slice(-2))
  return Number.isInteger(minute) && minute % 15 === 0
}
