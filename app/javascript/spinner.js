// The icon a busy link or button spins in place of its own, marked so it is found and removed when done.
export function spinner(mark, size = "size-5") {
  return `<svg data-${mark} class="${size} shrink-0 motion-safe:animate-spin" xmlns="http://www.w3.org/2000/svg"
    viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"
    stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M21 12a9 9 0 1 1-6.219-8.56" /></svg>`
}
