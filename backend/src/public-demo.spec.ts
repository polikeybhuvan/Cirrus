import { isPublicDemoRequestAllowed } from './public-demo';

describe('isPublicDemoRequestAllowed', () => {
  it.each(['GET', 'HEAD', 'OPTIONS'])(`allows read-only %s requests`, (method) => {
    expect(isPublicDemoRequestAllowed(method, '/api/projects')).toBe(true);
  });

  it.each(['/api/auth/login', '/api/auth/refresh', '/api/auth/logout'])(
    'allows session operation %s',
    (path) => expect(isPublicDemoRequestAllowed('POST', path)).toBe(true),
  );

  it('blocks account creation and resource mutations', () => {
    expect(isPublicDemoRequestAllowed('POST', '/api/auth/register')).toBe(false);
    expect(isPublicDemoRequestAllowed('POST', '/api/projects')).toBe(false);
    expect(isPublicDemoRequestAllowed('DELETE', '/api/projects/project-1')).toBe(false);
    expect(isPublicDemoRequestAllowed('PATCH', '/api/teams/team-1')).toBe(false);
  });

  it('ignores query strings when checking session paths', () => {
    expect(isPublicDemoRequestAllowed('POST', '/api/auth/login?source=demo')).toBe(true);
  });
});
