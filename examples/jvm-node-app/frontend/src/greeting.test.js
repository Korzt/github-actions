import { describe, it, expect } from 'vitest';
import { helloUrl } from './greeting.js';

describe('helloUrl', () => {
  it('adds the trimmed name', () => {
    expect(helloUrl('http://localhost:8080', ' Ada ')).toBe('http://localhost:8080/hello?name=Ada');
  });

  it('omits an empty name', () => {
    expect(helloUrl('http://localhost:8080', ' ')).toBe('http://localhost:8080/hello');
  });
});
