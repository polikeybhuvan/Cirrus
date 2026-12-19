import { Test, TestingModule } from '@nestjs/testing';
import { TraefikDriver } from './traefik.driver';

describe('TraefikDriver', () => {
  let driver: TraefikDriver;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [TraefikDriver],
    }).compile();

    driver = module.get<TraefikDriver>(TraefikDriver);
  });

  it('should generate identical Traefik labels as legacy ProjectsService', () => {
    const containerName = 'cirrus-app-test-uuid';
    const hostnames = ['test.cirrus.app', 'custom.com'];
    const port = 3000;

    const labels = driver.getApplicationLabels(containerName, hostnames, port, true) as string[];

    // Exact assertions mapped to previous manual logic
    expect(labels).toContain('traefik.enable=true');
    expect(labels).toContain('traefik.docker.network=cirrus-network');
    
    // Middlewares spoof logic
    const middlewareName = `${containerName}-spoof`;
    expect(labels).toContain(`traefik.http.middlewares.${middlewareName}.headers.customrequestheaders.Host=localhost`);
    expect(labels).toContain(`traefik.http.routers.${containerName}.middlewares=${middlewareName}`);

    // Router rules
    const expectedRule = 'Host("test.cirrus.app") || Host("custom.com")';
    expect(labels).toContain(`traefik.http.routers.${containerName}.rule=${expectedRule}`);
    
    // TLS & Entrypoints
    expect(labels).toContain(`traefik.http.routers.${containerName}.entrypoints=websecure`);
    expect(labels).toContain(`traefik.http.routers.${containerName}.tls.certresolver=letsencrypt`);

    // Port mapping
    expect(labels).toContain(`traefik.http.services.${containerName}.loadbalancer.server.port=${port}`);
  });

  it('uses plain HTTP without an ACME resolver in local development', () => {
    const previousNodeEnv = process.env.NODE_ENV;
    process.env.NODE_ENV = 'development';
    try {
      const labels = driver.getApplicationLabels('cirrus-app-local-test', ['sample.localhost'], 3000, true) as string[];
      expect(labels).toContain('traefik.http.routers.cirrus-app-local-test.entrypoints=web');
      expect(labels).not.toContain('traefik.http.routers.cirrus-app-local-test.tls.certresolver=letsencrypt');
    } finally {
      if (previousNodeEnv === undefined) delete process.env.NODE_ENV;
      else process.env.NODE_ENV = previousNodeEnv;
    }
  });
});
