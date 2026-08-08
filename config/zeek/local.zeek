# Zeek local site policy - custom configuration for e-HANJAR monitoring

# Load base protocols
@load base/protocols/http
@load base/protocols/dns
@load base/protocols/ssl
@load base/protocols/smtp
@load base/protocols/ssh
@load base/protocols/ftp
@load base/protocols/smb

# Load frameworks
@load base/frameworks/notice
@load base/frameworks/logging
@load base/frameworks/sumstats
@load base/frameworks/cluster
@load base/frameworks/intel
@load base/frameworks/files
@load base/frameworks/software

# Load protocols for credential extraction
@load base/protocols/kerberos
@load base/protocols/ldap
@load base/protocols/radius

# Tuning for high-volume traffic
redef capture_filters::restrict_filters = F;

# Enable HTTP logging with extended fields
redef HTTP::default_capture_password = T;

# SSL/TLS logging
redef SSL::disable_analyzer_after_detection = F;

# File extraction for malware analysis
redef FileExtract::default_limit = 50M;

# Intel framework - load threat intel feeds (opsional)
# @load policy/integration/collective-intel

# Custom notice policies for e-HANJAR
redef Notice::emailed_types += {
  Scan::Port_Scan,
  Scan::Host_Scan,
  Intel::Match,
  Files::Hash_Match
};

# Log all connections to conn.log (default)
# Enable additional logging
redef LogAscii::use_json = T;

# Custom packet filter to reduce noise
# filter traffic to/from management networks if needed
# redef capture_filters::restrict_filters = T;
# redef capture_filters::restricted_net = 192.168.100.0/24;

# Performance tuning
redef PacketFilter::default_capture_filter = "";
redef Fragment::max_fragment_count = 10000;
redef Fragment::max_fragment_size = 1000000;

# Output log directory
# Logs will be written to /usr/local/zeek/logs/ by default