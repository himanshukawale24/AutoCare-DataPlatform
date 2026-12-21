SELECT nodename, nodeport, isactive FROM pg_dist_node ORDER BY nodename;
SELECT shardid, nodename, nodeport, shard_size FROM citus_shards
WHERE table_name = 'vehicle_services'::regclass ORDER BY shardid;
