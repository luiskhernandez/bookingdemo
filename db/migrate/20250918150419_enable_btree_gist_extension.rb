class EnableBtreeGistExtension < ActiveRecord::Migration[8.0]
  def up
    enable_extension 'btree_gist' unless extension_enabled?('btree_gist')
  end

  def down
    disable_extension 'btree_gist' if extension_enabled?('btree_gist')
  end
end
