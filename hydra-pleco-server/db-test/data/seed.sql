-- Fixture for the db-tests suite
insert into Users (userName, emailAddress, password)
values ('alice', 'alice@example.org', '');

insert into Projects (name, displayName, description, enabled, hidden, owner, homepage)
values
  ('pleco', 'Pleco', 'A visible, enabled project', 1, 0, 'alice', 'https://example.org'),
  ('hidden', 'Hidden', 'A hidden project', 1, 1, 'alice', null),
  ('paused', 'Paused', 'A disabled project', 0, 0, 'alice', null);

insert into Jobsets
  (id, project, name, description, type, flake, emailOverride, enabled, enableEmail, hidden)
values
  (1, 'pleco', 'main', 'The main jobset', 1, 'github:sgillespie/hydra-pleco', '', 1, 0, 0),
  (2, 'pleco', 'staging', null, 1, 'github:sgillespie/hydra-pleco/staging', '', 0, 0, 1);

insert into JobsetEvals
  (id, jobset_id, timestamp, checkoutTime, evalTime, hasNewBuilds, hash, nrBuilds, nrSucceeded, flake)
values
  (1, 1, 1700000000, 2, 3, 1, 'deadbeef', 5, 5, 'github:sgillespie/hydra-pleco'),
  (2, 1, 1700000600, 1, 2, 0, 'cafebabe', null, null, null);

insert into Builds 
  (id, finished, timestamp, jobset_id, job, drvpath, system)
values 
  (
    1,
    0,
    1700001000,
    1,
    'x86_64-linux.packages.hydra-pleco-server:exe:hydra-pleco',
    '/nix/store/hbsksb5m05vgcw206xl83rh6j7zmry54-hydra-pleco-server-exe-hydra-pleco-0.1.0.0.drv',
    'x86_64-linux'
  );

insert into JobsetEvalMembers (eval, build, isnew) 
values (1, 1, 1);
