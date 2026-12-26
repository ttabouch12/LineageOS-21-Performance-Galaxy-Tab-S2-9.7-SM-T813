# Adreno idler (after arter97's design): when GPU is near-idle for idlewait samples, drop straight to the lowest freq.
[ "$OPTP" = 1 ] || exit 0
python3 - <<'PY'
p='drivers/devfreq/governor_msm_adreno_tz.c'; s=open(p).read()
helper = r'''
/* ---- t813: Adreno idler ---- */
static bool adreno_idler_active = true;
module_param(adreno_idler_active, bool, 0644);
static unsigned long idleworkload = 5000;	/* busy us per sample considered idle */
module_param(idleworkload, ulong, 0644);
static unsigned int idlewait = 15;		/* consecutive idle samples before forcing min */
module_param(idlewait, uint, 0644);
static unsigned int idlecount;
static int adreno_idler(struct devfreq_dev_status *stats, struct devfreq *devfreq, unsigned long *freq)
{
	int i; unsigned long fmin = ULONG_MAX;
	if (!adreno_idler_active)
		return 0;
	if (stats->busy_time < idleworkload) {
		if (idlecount < idlewait) { idlecount++; return 0; }
		for (i = 0; i < devfreq->profile->max_state; i++)
			if (devfreq->profile->freq_table[i] && devfreq->profile->freq_table[i] < fmin)
				fmin = devfreq->profile->freq_table[i];
		if (fmin != ULONG_MAX) { *freq = fmin; return 1; }
	} else {
		idlecount = 0;
	}
	return 0;
}

static int tz_get_target_freq('''
assert s.count('\nstatic int tz_get_target_freq(')==1
s=s.replace('\nstatic int tz_get_target_freq(', helper, 1)
a="""	*freq = stats.current_frequency;
	priv->bin.total_time += stats.total_time;
	priv->bin.busy_time += stats.busy_time;
"""
assert a in s
s=s.replace(a, a+"""
	if (adreno_idler(&stats, devfreq, freq))
		return 0;	/* t813: idler forced min freq */
""",1)
open(p,'w').write(s); print('adreno idler applied')
PY
