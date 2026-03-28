/**
 * Utility functions for conditional publishing
 */
class PublishUtils {
    
    /**
     * Get publish directory based on publishing mode
     * @param params Pipeline parameters
     * @param stage Stage/process name (e.g., '0_raw', 'RM2_output')
     * @param meta Sample metadata map
     * @return String path for publishDir
     */
    static String getPublishDir(params, stage, meta) {
        if (params.publish_by_sample) {
            // Sample-first: results/species/strain/stage
            return "${params.outdir}/${meta.species}/${meta.strain}/${stage}"
        } else {
            // Process-first: results/stage/species/strain (default)
            return "${params.outdir}/${stage}/${meta.species}/${meta.strain}"
        }
    }
}
