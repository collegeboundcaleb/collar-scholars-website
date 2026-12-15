const usPhonePattern = /^\(\d{3}\) \d{3}-\d{4}$/;

export function formatUsPhone(value: string) {
  let digits = value.replace(/\D/g, "");
  if (digits.length === 11 && digits.startsWith("1")) {
    digits = digits.slice(1);
  }
  if (digits.length > 10) return value;
  if (!digits) return "";
  if (digits.length <= 3) return `(${digits}`;
  if (digits.length <= 6) return `(${digits.slice(0, 3)}) ${digits.slice(3)}`;
  return `(${digits.slice(0, 3)}) ${digits.slice(3, 6)}-${digits.slice(6)}`;
}

export function isValidUsPhone(value: string) {
  return usPhonePattern.test(value);
}

export function isUsPhoneInput(value: string) {
  return /^[0-9() -]*$/.test(value);
}
