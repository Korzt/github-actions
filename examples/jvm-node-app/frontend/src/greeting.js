/** Builds the greeting URL for the backend's /hello endpoint. */
export function helloUrl(base, name) {
  const url = new URL('/hello', base);
  if (name && name.trim()) url.searchParams.set('name', name.trim());
  return url.toString();
}
